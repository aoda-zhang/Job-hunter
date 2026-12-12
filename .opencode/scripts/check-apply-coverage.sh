#!/bin/zsh
# Verify that every matched vacancy in a run has a real apply outcome.
#
# Usage: check-apply-coverage.sh <run-folder>
#
# A vacancy is in scope when either
#   - it appears as a row in a matched table of <run>/report.md (every source
#     section before the 已提交 / 受阻 / 说明 sections), or
#   - it has a subfolder containing jd.txt.
#
# It counts as attempted only when the report row and the evidence agree:
#   - 已提交 / Submitted -> reports/applications/YYYY-MM-DD.md row with status
#     Submitted, or fields.json applyStatus=submitted + applyAttemptedAt
#   - 受阻 / Blocked     -> log row Blocked/Failed with a concrete note, or
#     fields.json applyStatus=blocked + attemptEvidence, AND a non-empty
#     attempts[] trail in fields.json
#   - 跳过 / Skipped     -> log/fields Skipped with a concrete reason
#   - Inspected          -> verified external form inspection + applications log Inspected, only when externalApply=false
# #
# Attempt depth is gated, not assumed: a blocked row whose note claims there was
# no application form / an empty page must carry the §4e discovery scan in
# attempts[] (applyControls: 0 and formFields: 0); a page glance is not enough.
#
# "未开始", an empty cell, a claimed status with no evidence, a same-ATS
# generalisation, or an evidence note that only says the run ran out of time /
# continues next round counts as UNATTEMPTED. The exact list is written to
# <run>/.coverage-unattempted.json and the script exits 1, so a phase cannot
# finish while matched vacancies were never opened or were never really tried.
set -u
setopt NULL_GLOB

REPO="$(cd "$(dirname "$0")/../.." && pwd)"
RUN="${1:-}"
if [ -z "$RUN" ]; then
  RUN="$(find "$REPO/reports/daily" -mindepth 2 -maxdepth 2 -type d 2>/dev/null | sort | tail -n 1)"
fi
if [ -z "$RUN" ] || [ ! -d "$RUN" ]; then
  print -u2 -- "apply-coverage: run folder not found: ${RUN:-<none>}"
  exit 2
fi

DAY="$(basename "$(dirname "$RUN")")"
APPLOG="$REPO/reports/applications/$DAY.md"
CONFIG="${JOB_HUNTER_CONFIG:-$REPO/job-hunter.config.json}"

python3 - "$RUN" "$APPLOG" "$CONFIG" <<'PY'
import json
import os
import re
import sys

run, applog, config_path = sys.argv[1], sys.argv[2], sys.argv[3]
try:
    with open(config_path, encoding="utf-8") as fh:
        config = json.load(fh)
    external_apply = (config.get("applications") or {}).get("externalApply")
    is_needed_cover = (config.get("common") or {}).get("isNeededCover") is True
except Exception:
    external_apply = None
    is_needed_cover = False
ALLOW_INSPECTED = external_apply is False
ALLOWED = {"submitted", "blocked", "failed", "skipped"} | ({"inspected"} if ALLOW_INSPECTED else set())

# A note that only explains why the run stopped is not evidence that the
# vacancy was attempted. These phrases are rejected wherever they justify a
# status, which previously caused unattempted jobs to be mislabeled as blocked.
EXCUSE = re.compile(
    r"时间限制|时间不够|时间不足|没时间|来不及|列表太长|本轮未尝试|未尝试|"
    r"下一轮|待办队列|time limit|out of time|ran out|not attempted|"
    r"next round|too many jobs|too long|volume of jobs|queue for next|"
    r"\bsame ats\b|\bsame portal\b|\bsame form\b|\bsame as above\b|"
    r"\bidentical to\b|\bby analogy\b|同上|同样",
    re.I,
)

# A blocker that asserts the page has no form must carry the discovery scan
# from job-apply §4e. Without applyControls/formFields numbers it is
# indistinguishable from a one-snapshot glance at a page that did have a form.
ABSENCE = re.compile(
    r"no (application )?form|no apply (control|button|form)|"
    r"without (an )?(application )?form|blank page|empty page|"
    r"renders? (empty|nothing)|nothing to show|"
    r"无申请|没有申请|无表单|无申请控件|空白页|页面空白|页面为空",
    re.I,
)


def norm(text):
    text = (text or "").lower()
    text = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", text)
    text = re.sub(r"[^0-9a-zäöüß]+", " ", text)
    text = re.sub(r"\b[wmfd]\s+[wmfd]\s+[wmfd]\b", " ", text)
    text = re.sub(r"\ball genders?\b", " ", text)
    text = re.sub(r"\bdiverse\b", " ", text)
    return re.sub(r"\s+", " ", text).strip()


def url_of(cell):
    m = re.search(r"\((https?://[^)\s]+)\)", cell or "")
    return m.group(1) if m else ""


def cells_of(line):
    return [c.strip() for c in line.strip().strip("|").split("|")]


# ---------------------------------------------------------------- app log
log_rows = []
if os.path.exists(applog):
    with open(applog, encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if not line.startswith("|"):
                continue
            cells = cells_of(line)
            if len(cells) < 5 or set("".join(cells)) <= set("-: "):
                continue
            status = norm(cells[4])
            if status not in ALLOWED:
                continue
            log_rows.append({
                "company": norm(cells[1]),
                "title": norm(cells[2]),
                "status": status,
                "notes": (cells[7] if len(cells) > 7 else "").strip(),
            })


def log_status(company, title):
    """Best matching status for company+title, or None.

    A blocked/failed/skipped row needs a concrete note that is not an
    excuse, otherwise it proves nothing. Titles must match exactly, or by
    containment only when the shorter one has at least three tokens, so a
    different vacancy at the same company cannot lend its outcome."""
    c, t = norm(company), norm(title)
    best = None
    for row in log_rows:
        company_ok = not c or not row["company"] or c == row["company"] or c in row["company"] or row["company"] in c
        title_ok = (
            not t or not row["title"] or t == row["title"]
            or t.startswith(row["title"] + " ") or row["title"].startswith(t + " ")
        )
        if not (company_ok and title_ok):
            continue
        if row["status"] in {"blocked", "failed", "skipped"}:
            if len(row["notes"]) < 4 or EXCUSE.search(row["notes"]):
                continue
        best = row["status"]
        if best == "submitted":
            break
    return best


# ---------------------------------------------------------------- folders
folders = {}
for name in sorted(os.listdir(run)):
    folder = os.path.join(run, name)
    if not os.path.isdir(folder):
        continue
    meta = {}
    meta_path = os.path.join(folder, "cover-letter.json")
    if os.path.exists(meta_path):
        try:
            with open(meta_path, encoding="utf-8") as fh:
                meta = json.load(fh)
        except Exception:
            meta = {}
    fields = {}
    fields_path = os.path.join(folder, "fields.json")
    if os.path.exists(fields_path):
        try:
            with open(fields_path, encoding="utf-8") as fh:
                fields = json.load(fh)
        except Exception:
            fields = {}
    folders[name] = {
        "folder": name,
        "has_jd": os.path.exists(os.path.join(folder, "jd.txt")),
        "company": norm(meta.get("company") or name.split("-", 1)[0]),
        "role": norm(meta.get("role") or ""),
        "name": norm(name.replace("-", " ")),
        "status": norm(fields.get("applyStatus")),
        "attempted_at": fields.get("applyAttemptedAt"),
        "evidence": (fields.get("attemptEvidence") or fields.get("note") or ""),
        "fields": fields,
    }


def title_match(a, b):
    """Same vacancy title: equal, or one is the other with a trailing suffix.

    'software developer' matches 'software developer fokus secure ...', while
    'sap developer' does NOT match 'senior sap developer' — a different
    vacancy at the same company must never lend its outcome."""
    if not a or not b:
        return False
    return a == b or a.startswith(b + " ") or b.startswith(a + " ")


SENIORITY = {"senior", "junior", "lead", "staff", "principal", "sr", "jr"}


def title_match_loose(a, b):
    """Folder<->row mapping only: tolerate reordered words and extra tech words.

    Used to find a vacancy's jd.txt folder, never to accept a status."""
    if title_match(a, b):
        return True
    if not a or not b:
        return False
    ta, tb = set(a.split()), set(b.split())
    small, big = (ta, tb) if len(ta) <= len(tb) else (tb, ta)
    return bool(small) and small <= big and bool((big - small) - SENIORITY)


def folder_for(company, title):
    c, t = norm(company), norm(title)
    exact = []
    loose = []
    for name, info in folders.items():
        company_ok = bool(c) and (c in info["name"] or info["company"] in c or c in info["company"])
        title_ok = bool(t) and (
            title_match_loose(t, info["role"])
            or (not info["role"] and info["name"].endswith(t))
        )
        if company_ok and title_ok:
            exact.append(info)
        elif company_ok:
            loose.append(info)
    if exact:
        return exact[0]
    if len(loose) == 1:
        return loose[0]
    return None


def field_ok(info, wanted):
    if not info or not info["attempted_at"]:
        return False
    if info["status"] not in wanted:
        return False
    if info["status"] == "inspected":
        if info["fields"].get("applyForm") != "inspected" or not info["fields"].get("applyUrl"):
            return False
    if info["status"] in {"blocked", "failed", "skipped"}:
        if len(info["evidence"].strip()) < 4 or EXCUSE.search(info["evidence"]):
            return False
    return True


def attempts_of(info):
    if not info:
        return []
    value = info["fields"].get("attempts")
    return value if isinstance(value, list) else []


def attempts_ok(info):
    """Non-empty append-only attempts[] trail with a time, a target and no excuse."""
    entries = attempts_of(info)
    if not entries:
        return False
    for entry in entries:
        if not isinstance(entry, dict):
            return False
        if not entry.get("at") or not (entry.get("url") or entry.get("action")):
            return False
        if EXCUSE.search(str(entry.get("result") or "")):
            return False
    return True


def read_only_external_inspection(info):
    """A verified discovery inspection is a complete outcome when external apply is disabled."""
    if external_apply or not info:
        return False
    fields = info["fields"]
    return (
        norm(fields.get("applyType")) == "external"
        and norm(fields.get("applyStatus")) == "inspected"
        and norm(fields.get("applyForm")) in {"inspected", "blocked"}
        and bool(fields.get("applyInspectedAt"))
        and bool(fields.get("applyUrl"))
        and bool(fields.get("applyChannel"))
    )


def needs_jd(info):
    """A saved JD is mandatory only when this vacancy needs a cover letter."""
    if not info:
        return False
    fields = info["fields"]
    return (
        is_needed_cover
        or os.path.exists(os.path.join(run, info["folder"], "cover-letter.json"))
        or bool(fields.get("coverLetterDraft"))
        or fields.get("coverLetterField") is True
        or fields.get("coverLetterRequired") is True
    )


def absence_scan_ok(info):
    """The §4e discovery scan: applyControls == 0 AND formFields == 0."""
    for entry in attempts_of(info):
        if not isinstance(entry, dict):
            continue
        if entry.get("applyControls") == 0 and entry.get("formFields") == 0:
            return True
    return False


# ---------------------------------------------------------------- report rows
SKIP_SECTION = re.compile(
    r"^(受阻|blocked|需要注册|needs registration|需要登录|需要你回答|说明|notes|limitations|"
    r"每个搜索词|结果|per-search|results|feed-sourced|feed-sourced jobs)",
    re.I,
)
FORM_TO_STATUS = {
    "submitted": {"submitted"},
    "blocked": {"blocked", "failed"},
    "skipped": {"skipped"},
    "inspected": {"inspected"},
    "failed": {"failed", "blocked"},
}
EXCUSE_CELL = EXCUSE


def classify_form(cell):
    c = (cell or "").strip()
    low = c.lower()
    if c.startswith("跳过") or low.startswith("skip"):
        return "skipped"
    if "inspected" in low or "只读检查" in c or "已检查" in c:
        return "inspected"
    if "未提交" in c or "not submitted" in low:
        return "none"
    if "not external" in low or "非外部" in c:
        return "skipped"
    if "已提交" in c or "submitted" in low:
        return "submitted"
    if "受阻" in c or "blocked" in low:
        return "blocked"
    if "失败" in c or "failed" in low:
        return "failed"
    return "none"


report_rows = []
report_path = os.path.join(run, "report.md")
if os.path.exists(report_path):
    section = ""
    with open(report_path, encoding="utf-8") as fh:
        for line in fh:
            line = line.rstrip("\n")
            if line.startswith("## "):
                section = line[3:].strip()
                continue
            if not line.startswith("|") or SKIP_SECTION.match(section):
                continue
            cells = cells_of(line)
            if len(cells) < 9 or not re.match(r"^\d+$", cells[0]):
                continue
            if set("".join(cells)) <= set("-: "):
                continue
            report_rows.append({
                "company": cells[1],
                "notes": cells[2],
                "form": cells[3],
                "url": url_of(cells[4]),
                "title": cells[6],
                "section": section,
            })

# ---------------------------------------------------------------- verdict
unattempted = []
attempted = 0
used_folders = set()
for row in report_rows:
    kind = classify_form(row["form"])
    if kind == "inspected" and not ALLOW_INSPECTED:
        kind = "none"
    company, title = row["company"], row["title"]
    info = folder_for(company, title)
    if info:
        used_folders.add(info["folder"])

    # A verified discovery inspection is the terminal state for external forms
    # when the user has disabled external applications. It is not an application
    # attempt and does not require applyAttemptedAt or an attempts[] trail.
    if kind == "inspected" and not external_apply and read_only_external_inspection(info) and log_status(company, title) == "inspected":
        if needs_jd(info) and not info["has_jd"]:
            unattempted.append({
                "company": company, "title": title, "url": row["url"],
                "reason": "cover letter required but no jd.txt was archived",
                "folder": info["folder"],
            })
        else:
            attempted += 1
        continue

    if kind == "inspected":
        unattempted.append({
            "company": company, "title": title, "url": row["url"],
            "reason": "Inspected status lacks verified external read-only inspection evidence",
            "folder": info and info["folder"],
        })
        continue

    if kind == "skipped":
        # Duplicate-location rows are legitimately never opened; they still
        # need a logged Skipped reason that is not an excuse.
        logged = log_status(company, title)
        if logged in {"skipped", "failed"} or field_ok(info, {"skipped", "failed"}):
            attempted += 1
            continue
        unattempted.append({
            "company": company, "title": title, "url": row["url"],
            "reason": "skipped without a logged, concrete reason",
            "folder": info and next((n for n, i in folders.items() if i is info), ""),
        })
        continue

    if kind == "none":
        unattempted.append({
            "company": company, "title": title, "url": row["url"],
            "reason": "no apply outcome recorded (" + (row["form"] or "empty form cell") + ")",
            "folder": info and next((n for n, i in folders.items() if i is info), ""),
        })
        continue

    wanted = FORM_TO_STATUS[kind]
    logged = log_status(company, title)
    evidence_ok = field_ok(info, wanted) if kind == "inspected" else (logged in wanted or field_ok(info, wanted))

    if evidence_ok and kind in {"blocked", "failed"}:
        if not attempts_ok(info):
            unattempted.append({
                "company": company, "title": title, "url": row["url"],
                "reason": "status claimed without an attempts[] trail (attempt depth not evidenced)",
                "folder": info and next((n for n, i in folders.items() if i is info), ""),
            })
            continue
        claimed = " ".join([row["notes"] or "", (info or {}).get("evidence") or ""])
        if ABSENCE.search(claimed) and not absence_scan_ok(info):
            unattempted.append({
                "company": company, "title": title, "url": row["url"],
                "reason": "claims no form/empty page without the §4e scan (applyControls=0, formFields=0)",
                "folder": info and next((n for n, i in folders.items() if i is info), ""),
            })
            continue

    if evidence_ok:
        if not info or (needs_jd(info) and not info["has_jd"]):
            # A saved JD is required only when this vacancy needs a cover letter.
            unattempted.append({
                "company": company, "title": title, "url": row["url"],
                "reason": "attempted but required jd.txt was not archived",
                "folder": info and info["folder"],
            })
            continue
        attempted += 1
        continue

    if kind == "submitted":
        reason = "claimed as submitted but no Submitted row in the application log or fields.json"
    elif kind == "blocked":
        reason = "claimed as " + kind + " but no matching evidence in the application log or fields.json"
    else:
        reason = "no apply outcome recorded"
    unattempted.append({
        "company": company, "title": title, "url": row["url"], "reason": reason,
        "folder": info and next((n for n, i in folders.items() if i is info), ""),
    })

# Folders with jd.txt that no report row claimed still need an outcome.
# A folder whose role duplicates an already-claimed folder is the same vacancy
# under a second folder name, not an extra job.
used_roles = [info["role"] for info in folders.values()
              if info["folder"] in used_folders and info["role"]]
extra_total = 0
for name, info in folders.items():
    if not info["has_jd"] or info["folder"] in used_folders:
        continue
    if info["role"] and any(title_match_loose(info["role"], role) for role in used_roles):
        continue
    extra_total += 1
    extra_logged = log_status(info["company"], info["role"])
    if extra_logged == "inspected":
        extra_ok = not external_apply and read_only_external_inspection(info)
    else:
        extra_ok = bool(field_ok(info, ALLOWED) or extra_logged)
    if extra_ok and info["status"] in {"blocked", "failed"} and not attempts_ok(info):
        extra_ok = False
    if extra_ok:
        attempted += 1
    else:
        unattempted.append({
            "company": info["company"] or name, "title": info["role"] or name,
            "url": "", "reason": "folder has no apply outcome and no report row",
            "folder": name,
        })

total = len(report_rows) + extra_total
print(f"apply-coverage: run={run}")
print(f"apply-coverage: matched={total} attempted={attempted} unattempted={len(unattempted)}")

list_path = os.path.join(run, ".coverage-unattempted.json")
if unattempted:
    print("apply-coverage: UNATTEMPTED matched vacancies (no real apply outcome):")
    for item in unattempted:
        print(f"  - {item['company']} :: {item['title']} :: {item['reason']}")
    with open(list_path, "w", encoding="utf-8") as fh:
        json.dump(unattempted, fh, ensure_ascii=False, indent=2)
    print(f"apply-coverage: list written to {list_path}")
    print("apply-coverage: FAIL — open and attempt every listed vacancy, one at a time, before finishing the run")
    sys.exit(1)

if os.path.exists(list_path):
    os.remove(list_path)
print("apply-coverage: OK")
PY
exit $?
