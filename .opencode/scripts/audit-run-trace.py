#!/usr/bin/env python3
"""Independent trace audit for one apply run.

The audit does not trust the report or fields.json. It reads the browser calls
that OpenCode itself recorded for the run (read-only), gives every blocked
vacancy an attempt-depth verdict, and writes a work queue for one retry round.

Usage:
  audit-run-trace.py <run-folder> [--since EPOCH] [--until EPOCH] [--repo PATH]

Output:
  <run>/audit/trace.json   full verdicts
  <run>/audit/retry.json   thin/fabricated rows only (the one retry round)
  stdout                   one summary line

Verdicts:
  ok           the record matches what the browser actually did
  thin         the recorded attempt is too shallow to support "blocked"
  fabricated   verification says pass but the form was never touched

Exit: 0 when the audit ran (whatever it found), 2 when the trace is unavailable.
This script never writes report.md, the applications log or fields.json.
"""

import argparse
import datetime as dt
import json
import os
import re
import sqlite3
import sys

PLATFORM_HOSTS = ("linkedin.com", "indeed.com", "smartapply.indeed.com")
INTERACTION_OPS = {"click", "fill", "type", "select", "upload", "press", "drag"}
SNAPSHOT_OPS = {"snapshot", "eval"}

ABSENCE = re.compile(
    r"no\s+(?:[a-z]+\s+){0,3}(?:application\s+)?form\b|no apply (control|button|form|link)|"
    r"without (an )?(application )?form|blank page|empty page|"
    r"renders? (empty|nothing)|nothing to show|"
    r"无申请|没有申请|无表单|无申请控件|空白页|页面空白|页面为空",
    re.I,
)
WALL = re.compile(
    r"account|registration|register|login|log in|sign in|sign-in|password|"
    r"verification code|email code|sso|authentication|profile|"
    r"档案|账户|帐号|注册|登录|验证码|认证|密码",
    re.I,
)
QUESTION = re.compile(
    r"unanswerable|no configured|not configured|missing config|help\.json|"
    r"无配置|未配置|没有配置|必填|question",
    re.I,
)
EXPIRED = re.compile(
    r"\b404\b|expired|no longer (accepting|available|online)|posting (closed|removed)|"
    r"not found|已关闭|过期|职位已下架",
    re.I,
)
DENIED = re.compile(
    r"access denied|403 forbidden|err_too_many_redirects|too many redirects|"
    r"request blocked|not available in your region|geo.?block|"
    r"拒绝访问|访问被拒绝|地区限制",
    re.I,
)
WALL_EVIDENCE = re.compile(
    r"password|sign in|log in|create an account|create account|register|"
    r"verification code|security code|one-time code|bewerberkonto|passwort|"
    r"anmelden|konto erstellen|验证码|密码|登录|注册",
    re.I,
)
APPLY_CLICK = re.compile(
    r"Apply|Easy Apply|Jetzt bewerben|Bewerben|Apply now|Apply Now|Schnellbewerbung", re.I
)


def norm(text):
    text = (text or "").lower()
    text = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", text)
    text = re.sub(r"[^0-9a-zäöüß]+", " ", text)
    return re.sub(r"\s+", " ", text).strip()


def cells(line):
    return [c.strip() for c in line.strip().strip("|").split("|")]


def url_of(cell):
    m = re.search(r"\((https?://[^)\s]+)\)", cell or "")
    return m.group(1) if m else ""


def job_id(url):
    for pattern in (r"/jobs/view/(\d+)", r"[?&]jk=([0-9a-f]+)", r"/viewjob/([0-9a-z]+)"):
        m = re.search(pattern, url or "")
        if m:
            return m.group(1)
    return None


def read_report(run):
    """Matched rows only, in report order."""
    rows = []
    section = ""
    path = os.path.join(run, "report.md")
    if not os.path.exists(path):
        return rows
    with open(path, encoding="utf-8") as fh:
        for line in fh:
            line = line.rstrip("\n")
            if line.startswith("## "):
                section = line[3:].strip()
                continue
            if re.match(r"^(排除|excluded|受阻|blocked|需要你回答|notes|说明)", section, re.I):
                continue
            if not line.startswith("|"):
                continue
            c = cells(line)
            if len(c) < 9 or not re.match(r"^\d+$", c[0]):
                continue
            rows.append(
                {
                    "company": c[1],
                    "notes": c[2],
                    "form": c[3],
                    "url": url_of(c[4]),
                    "title": c[6],
                    "section": section,
                }
            )
    return rows


def normalised(name):
    return norm(name.replace("-", " "))


def locate_fields(run, company, title):
    """Best folder match for the vacancy; a wrong sibling would lend its evidence."""
    c, t = norm(company), norm(title)
    tw = [w for w in t.split() if len(w) > 2]
    best, best_score = "", -1
    for name in sorted(os.listdir(run)):
        folder = os.path.join(run, name)
        if not os.path.isdir(folder) or not os.path.exists(os.path.join(folder, "jd.txt")):
            continue
        fname = normalised(name)
        if c and c not in fname and fname not in c:
            continue
        hits = sum(1 for w in tw if w in fname)
        if tw and hits == 0:
            continue
        score = hits * 10 - len(fname.split())
        if score > best_score:
            best, best_score = folder, score
    if not best:
        return "", {}
    path = os.path.join(best, "fields.json")
    if os.path.exists(path):
        try:
            with open(path, encoding="utf-8") as fh:
                return best, json.load(fh)
        except Exception:
            return best, {}
    return best, {}


def scan_ok(fields):
    entries = fields.get("attempts")
    if not isinstance(entries, list):
        return False
    for entry in entries:
        if isinstance(entry, dict) and entry.get("applyControls") == 0 and entry.get("formFields") == 0:
            return True
    return False


def verification_all_pass(fields):
    v = fields.get("verification")
    if not isinstance(v, dict) or not v:
        return False
    return all(str(x).strip().lower() == "pass" for x in v.values())


def find_db():
    return os.environ.get("OPENCODE_DB") or os.path.expanduser("~/.local/share/opencode/opencode.db")


def load_events(db, repo, since_ms, until_ms):
    if not os.path.exists(db):
        return None, []
    try:
        conn = sqlite3.connect("file:%s?mode=ro" % db, uri=True)
        # Sessions that overlap the phase window. The phase may run inside a
        # session created earlier (discovery + apply in one session).
        sids = [
            r[0]
            for r in conn.execute(
                "select id from session_v2 where directory=(?) and time_created<=? and time_updated>=?",
                (repo, until_ms, since_ms),
            )
        ]
        if not sids:
            return conn, []
        marks = ",".join("?" for _ in sids)
        events = []
        for tc, data in conn.execute(
            "select time_created,data from session_part where session_id in (%s) and type='tool' order by time_created,ordinal" % marks,
            sids,
        ):
            if not (since_ms <= tc <= until_ms + 60000):
                continue
            try:
                part = json.loads(data)
            except Exception:
                continue
            if part.get("state", {}).get("status") != "completed":
                continue
            name = part.get("name") or ""
            inp = part.get("state", {}).get("input") or {}
            content = "".join(
                x.get("text", "") for x in (part.get("state", {}).get("content") or []) if isinstance(x, dict)
            )
            if name == "execute":
                code = inp.get("code") or ""
                ops = re.findall(r"tools\.browse\.([a-z_]+)\(", code)
            elif name.startswith("browse"):
                code = json.dumps(inp)
                ops = [name.split("_", 1)[-1] if "_" in name else "browse"]
            else:
                continue
            events.append(
                {
                    "t": tc,
                    "code": code,
                    "ops": ops,
                    "text": content,
                }
            )
        return conn, events
    except Exception:
        return None, []


def stats_for(segment):
    ops = [op for e in segment for op in e["ops"]]
    interactions = sum(1 for op in ops if op in INTERACTION_OPS)
    snapshots = sum(1 for op in ops if op in SNAPSHOT_OPS)
    fills = sum(1 for op in ops if op in {"fill", "type", "select", "upload"})
    apply_idx = None
    for i, e in enumerate(segment):
        if "click" in e["ops"] and APPLY_CLICK.search(e["code"]):
            apply_idx = i
    after = segment[apply_idx + 1 :] if apply_idx is not None else segment
    landing_read = any(op in SNAPSHOT_OPS for e in after for op in e["ops"])
    wall_text = " ".join(e["text"] for e in after if any(op in SNAPSHOT_OPS for op in e["ops"]))[:40000]
    return {
        "calls": len(segment),
        "ops": len(ops),
        "interactions": interactions,
        "snapshots": snapshots,
        "fills": fills,
        "apply_click": apply_idx is not None,
        "landing_read": landing_read,
        "wall_evidence": bool(WALL_EVIDENCE.search(wall_text)),
        "seconds": round((segment[-1]["t"] - segment[0]["t"]) / 1000) if segment else 0,
    }


def claim_of(text):
    # A note can say both "blank page" and "account required"; the wall is the
    # real claim in that case, so it must win over the absence wording.
    if QUESTION.search(text):
        return "question"
    if EXPIRED.search(text):
        return "expired"
    if DENIED.search(text):
        return "denied"
    if WALL.search(text):
        return "wall"
    if ABSENCE.search(text):
        return "absence"
    return "other"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("run")
    ap.add_argument("--since", type=int, default=None, help="epoch seconds")
    ap.add_argument("--until", type=int, default=None, help="epoch seconds")
    ap.add_argument("--repo", default=os.getcwd())
    ap.add_argument("--dry-run", action="store_true", help="print verdicts, write nothing")
    args = ap.parse_args()

    run = os.path.abspath(args.run)
    day = os.path.basename(os.path.dirname(run))
    m = re.search(r"(\d{4}-\d{2}-\d{2})-(\d{4})$", os.path.basename(run))
    if args.since:
        since = dt.datetime.fromtimestamp(args.since)
    elif m:
        since = dt.datetime.strptime(m.group(1) + " " + m.group(2), "%Y-%m-%d %H%M")
    else:
        since = dt.datetime.now() - dt.timedelta(hours=2)
    until = dt.datetime.fromtimestamp(args.until) if args.until else dt.datetime.now()
    since_ms, until_ms = since.timestamp() * 1000, until.timestamp() * 1000

    rows = read_report(run)
    conn, events = load_events(find_db(), os.path.abspath(args.repo), since_ms, until_ms)
    if conn is None:
        print("audit: trace unavailable (OpenCode database not readable)")
        os.makedirs(os.path.join(run, "audit"), exist_ok=True)
        json.dump({"status": "unavailable"}, open(os.path.join(run, "audit", "trace.json"), "w"))
        return 2

    for r in rows:
        r["id"] = job_id(r["url"])
        r["start"] = None
        r["verdict"] = "ok"
        r["reasons"] = []
        r["stats"] = {}
        r["folder"], r["fields"] = locate_fields(run, r["company"], r["title"])
        r["claim"] = claim_of(
            " ".join([r["notes"], r["form"], str(r["fields"].get("note", ""))])
        )

    for r in rows:
        if not r["id"]:
            continue
        for e in events:
            if r["id"] in e["code"] or r["id"] in e["text"]:
                r["start"] = e["t"]
                break

    ordered = sorted([r for r in rows if r["start"]], key=lambda r: r["start"])
    for i, r in enumerate(ordered):
        end = ordered[i + 1]["start"] if i + 1 < len(ordered) else until_ms
        segment = [e for e in events if r["start"] <= e["t"] < end]
        r["stats"] = stats_for(segment)

    # Verdicts for blocked rows only.
    for r in rows:
        if not re.search(r"受阻|blocked", r["form"], re.I):
            continue
        s = r["stats"]
        if r["claim"] == "question":
            r["verdict"] = "ok"
            continue
        if not r["start"]:
            r["verdict"], r["reasons"] = "thin", ["no browser trace for this vacancy"]
            continue
        if r["claim"] in {"expired", "denied"}:
            r["verdict"] = "ok"
            continue
        if r["claim"] == "absence":
            if not scan_ok(r["fields"]):
                r["verdict"] = "thin"
                r["reasons"].append("absence claim without the §4e scan (applyControls/formFields)")
            elif s["calls"] < 2 or not s["snapshots"]:
                r["verdict"] = "thin"
                r["reasons"].append("no landing-page read after opening the posting")
            continue
        # wall / other
        if not s["apply_click"]:
            r["verdict"] = "thin"
            r["reasons"].append("no Apply click recorded on this vacancy's own page")
        elif not s["landing_read"]:
            r["verdict"] = "thin"
            r["reasons"].append("Apply clicked, landing page never read")
        elif r["claim"] == "wall" and not s["wall_evidence"]:
            r["verdict"] = "thin"
            r["reasons"].append("landing-page text does not show the claimed wall")
        elif s["interactions"] <= 2 and s["calls"] <= 2:
            r["verdict"] = "thin"
            r["reasons"].append("≤2 interactions on the employer page")

        if verification_all_pass(r["fields"]) and s["fills"] == 0 and s["interactions"] <= 1:
            r["verdict"] = "fabricated"
            r["reasons"] = ["verification says pass but the form was never touched"]

    question_n = sum(1 for r in rows if r["claim"] == "question")
    blocked_n = sum(1 for r in rows if re.search(r"受阻|blocked", r["form"], re.I))
    denom = len(rows) - question_n
    ratio = round((blocked_n - question_n) / denom, 3) if denom else 0.0
    thin = [r for r in rows if r["verdict"] in {"thin", "fabricated"}]
    counts = {
        "ok": sum(1 for r in rows if r["verdict"] == "ok"),
        "thin": sum(1 for r in rows if r["verdict"] == "thin"),
        "fabricated": sum(1 for r in rows if r["verdict"] == "fabricated"),
    }
    # A good day can still hide a handful of give-ups: 2026-12-09 20:30 had a
    # 35% block rate but 4 shallow attempts. Three is the floor.
    triggered = (ratio > 0.5 and len(thin) >= 1) or len(thin) >= 3

    out = {
        "status": "ok",
        "run": run,
        "window": {"since": since.isoformat(), "until": until.isoformat()},
        "matched": len(rows),
        "blocked": blocked_n,
        "questionBlockers": question_n,
        "abandonRatio": ratio,
        "triggered": triggered,
        "maxRounds": 1,
        "counts": counts,
        "rows": [
            {
                "company": r["company"],
                "title": r["title"],
                "url": r["url"],
                "claim": r["claim"],
                "verdict": r["verdict"],
                "reasons": r["reasons"],
                **r["stats"],
            }
            for r in rows
            if re.search(r"受阻|blocked", r["form"], re.I)
        ],
    }
    if args.dry_run:
        for r in rows:
            if not re.search(r"受阻|blocked", r["form"], re.I):
                continue
            print(
                "  %-5s %-28s %-40s claim=%-8s calls=%d int=%d snap=%d land=%s"
                % (
                    r["verdict"].upper(),
                    r["company"][:28],
                    r["title"][:40],
                    r["claim"],
                    r["stats"].get("calls", 0),
                    r["stats"].get("interactions", 0),
                    r["stats"].get("snapshots", 0),
                    r["stats"].get("landing_read"),
                )
            )
            if r["reasons"]:
                print("        " + "; ".join(r["reasons"]))
        print(
            "audit: matched=%d blocked=%d question=%d ratio=%.3f ok=%d thin=%d fabricated=%d triggered=%s"
            % (len(rows), blocked_n, question_n, ratio, counts["ok"], counts["thin"], counts["fabricated"], triggered)
        )
        return 0

    audit_dir = os.path.join(run, "audit")
    os.makedirs(audit_dir, exist_ok=True)
    with open(os.path.join(audit_dir, "trace.json"), "w", encoding="utf-8") as fh:
        json.dump(out, fh, ensure_ascii=False, indent=2)
    with open(os.path.join(audit_dir, "retry.json"), "w", encoding="utf-8") as fh:
        json.dump(
            [
                {
                    "company": r["company"],
                    "title": r["title"],
                    "url": r["url"],
                    "reason": "; ".join(r["reasons"]),
                }
                for r in thin
            ],
            fh,
            ensure_ascii=False,
            indent=2,
        )

    # Local, human-readable trace. Never job-audit.md: its merged table is the
    # next run's dedupe source, and a second table there would be misread.
    audit_md = os.path.join(audit_dir, "trace.txt")
    if True:
        with open(audit_md, "w", encoding="utf-8") as fh:
            fh.write("\n## Trace 审计（%s）\n\n" % until.strftime("%H:%M"))
            fh.write("| 指标 | 值 |\n|---|---|\n")
            fh.write("| matched | %d |\n" % len(rows))
            fh.write("| blocked | %d |\n" % blocked_n)
            fh.write("| question-blocker（不计入比例） | %d |\n" % question_n)
            fh.write("| abandonRatio | %.3f |\n" % ratio)
            fh.write("| ok / thin / fabricated | %d / %d / %d |\n" % (counts["ok"], counts["thin"], counts["fabricated"]))
            fh.write("| triggered | %s |\n" % ("true" if triggered else "false"))
            if thin:
                fh.write("\n| # | 公司 | 职位 | 判定 | 原因 |\n|---|---|---|---|---|\n")
                for i, r in enumerate(thin, 1):
                    fh.write(
                        "| %d | %s | %s | %s | %s |\n"
                        % (i, r["company"], r["title"], r["verdict"], "; ".join(r["reasons"]))
                    )

    audit_line = os.path.normpath(os.path.join(run, "..", "..", "..", "runs", "audit-" + day + ".jsonl"))
    try:
        with open(audit_line, "a", encoding="utf-8") as fh:
            fh.write(
                json.dumps(
                    {
                        "phase": "audit",
                        "finishedAt": until.isoformat(),
                        "reportPath": os.path.relpath(os.path.join(run, "report.md"), os.getcwd()),
                        "thin": counts["thin"],
                        "fabricated": counts["fabricated"],
                        "abandonRatio": ratio,
                        "triggered": triggered,
                    },
                    ensure_ascii=False,
                )
                + "\n"
            )
    except Exception:
        pass

    print(
        "audit: matched=%d blocked=%d question=%d ratio=%.3f ok=%d thin=%d fabricated=%d triggered=%s"
        % (len(rows), blocked_n, question_n, ratio, counts["ok"], counts["thin"], counts["fabricated"], triggered)
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
