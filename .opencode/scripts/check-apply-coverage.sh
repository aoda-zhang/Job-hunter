#!/bin/zsh
# Verify that every matched vacancy in a run has a real apply outcome.
#
# Usage: check-apply-coverage.sh <run-folder>
#
# A matched vacancy is a subfolder of the run that contains jd.txt (every
# matched row gets one). It counts as attempted when either:
#   - its company + title appear in reports/applications/YYYY-MM-DD.md with a
#     real status (Submitted, Blocked, Failed, Skipped, Filled), or
#   - its fields.json carries applyStatus in that set plus applyAttemptedAt.
#
# Anything else is unattempted and makes the script exit 1, so a run cannot
# finish silently with matched jobs that were never opened.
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

python3 - "$RUN" "$APPLOG" <<'PY'
import json
import os
import re
import sys

run, applog = sys.argv[1], sys.argv[2]
ALLOWED = {"submitted", "blocked", "failed", "skipped", "filled"}


def norm(text):
    text = (text or "").lower()
    text = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", text)
    text = re.sub(r"[^0-9a-zäöüß]+", " ", text)
    # Gender markers vary between the report title and the application log.
    text = re.sub(r"\b[wmfd]\s+[wmfd]\s+[wmfd]\b", " ", text)
    text = re.sub(r"\ball genders?\b", " ", text)
    text = re.sub(r"\bdiverse\b", " ", text)
    return re.sub(r"\s+", " ", text).strip()


rows = []
if os.path.exists(applog):
    with open(applog, encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if not line.startswith("|"):
                continue
            cells = [c.strip() for c in line.strip("|").split("|")]
            if len(cells) < 5:
                continue
            if set("".join(cells)) <= set("-: "):
                continue
            status = norm(cells[4]) if len(cells) > 4 else ""
            if status not in ALLOWED:
                continue
            rows.append({
                "company": norm(cells[1]),
                "title": norm(cells[2]),
                "status": status,
                "notes": cells[7] if len(cells) > 7 else "",
            })


def in_log(company, title):
    c, t = norm(company), norm(title)
    for row in rows:
        company_ok = not c or not row["company"] or c in row["company"] or row["company"] in c
        title_ok = not t or t in row["title"] or row["title"] in t
        if not (company_ok and title_ok):
            continue
        # A blocked/failed/skipped row must carry a concrete note; a bare
        # status with no evidence is not proof that the job was attempted.
        if row["status"] in {"blocked", "failed", "skipped"} and len(row["notes"].strip()) < 4:
            continue
        return True
    return False


matched = attempted = 0
unattempted = []
for name in sorted(os.listdir(run)):
    folder = os.path.join(run, name)
    if not os.path.isdir(folder) or not os.path.exists(os.path.join(folder, "jd.txt")):
        continue
    matched += 1
    meta = {}
    meta_path = os.path.join(folder, "cover-letter.json")
    if os.path.exists(meta_path):
        try:
            with open(meta_path, encoding="utf-8") as fh:
                meta = json.load(fh)
        except Exception:
            meta = {}
    company = meta.get("company") or name.split("-", 1)[0]
    title = meta.get("role") or name

    fields = {}
    fields_path = os.path.join(folder, "fields.json")
    if os.path.exists(fields_path):
        try:
            with open(fields_path, encoding="utf-8") as fh:
                fields = json.load(fh)
        except Exception:
            fields = {}
    status = norm(fields.get("applyStatus"))
    recorded = status in ALLOWED and bool(fields.get("applyAttemptedAt"))
    if recorded and status in {"blocked", "failed", "skipped"} and not (fields.get("attemptEvidence") or fields.get("note")):
        recorded = False

    if recorded or in_log(company, title):
        attempted += 1
    else:
        unattempted.append((name, company, title, status or "none"))

print(f"apply-coverage: run={run}")
print(f"apply-coverage: matched={matched} attempted={attempted} unattempted={matched - attempted}")
if unattempted:
    print("apply-coverage: UNATTEMPTED matched vacancies (no real apply outcome):")
    for folder, company, title, status in unattempted:
        print(f"  - {folder} :: {company} :: {title} :: applyStatus={status}")
    print("apply-coverage: FAIL — open and attempt every listed vacancy, one at a time, before finishing the run")
    sys.exit(1)
print("apply-coverage: OK")
PY
exit $?
