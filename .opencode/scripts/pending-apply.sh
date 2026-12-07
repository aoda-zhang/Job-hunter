#!/bin/zsh
# Cross-run apply carry-over queue.
#
# When a run cannot finish its apply pass, the unattempted matched vacancies are
# written here instead of being labelled with an invented time limit. The next
# run applies them first and must never treat them as duplicates, even though
# they already appear in the previous run's job-audit.md.
#
# Usage:
#   pending-apply.sh add <unattempted.json>   merge a .coverage-unattempted.json
#   pending-apply.sh list                     print open entries, one per line
#   pending-apply.sh reconcile [app-log...]   drop entries with a real outcome
#   pending-apply.sh clear <url|all>          remove one entry or the whole queue
set -u
setopt NULL_GLOB

REPO="$(cd "$(dirname "$0")/../.." && pwd)"
QUEUE="$REPO/reports/runs/pending-apply.json"
mkdir -p "$REPO/reports/runs"

python3 - "$REPO" "$QUEUE" "$@" <<'PY'
import json
import os
import re
import sys
from datetime import datetime

repo, queue, *argv = sys.argv[1:]
cmd = argv[0] if argv else "list"
ALLOWED = {"submitted", "blocked", "failed", "skipped", "filled"}
EXCUSE = re.compile(
    r"时间限制|时间不够|时间不足|没时间|来不及|列表太长|本轮未尝试|未尝试|"
    r"下一轮|待办队列|time limit|out of time|ran out|not attempted|"
    r"next round|too many jobs|too long|volume of jobs|queue for next",
    re.I,
)


def load():
    if not os.path.exists(queue):
        return {"entries": []}
    try:
        with open(queue, encoding="utf-8") as fh:
            data = json.load(fh)
        if not isinstance(data, dict) or not isinstance(data.get("entries"), list):
            raise ValueError
        return data
    except Exception:
        return {"entries": []}


def save(data):
    tmp = queue + ".tmp"
    with open(tmp, "w", encoding="utf-8") as fh:
        json.dump(data, fh, ensure_ascii=False, indent=2)
    os.replace(tmp, queue)


def norm(text):
    text = (text or "").lower()
    text = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", text)
    text = re.sub(r"[^0-9a-zäöüß]+", " ", text)
    text = re.sub(r"\b[wmfd]\s+[wmfd]\s+[wmfd]\b", " ", text)
    text = re.sub(r"\ball genders?\b", " ", text)
    text = re.sub(r"\bdiverse\b", " ", text)
    return re.sub(r"\s+", " ", text).strip()


def key(entry):
    if entry.get("url"):
        return entry["url"]
    return norm(entry.get("company")) + "::" + norm(entry.get("title"))


def cells_of(line):
    return [c.strip() for c in line.strip().strip("|").split("|")]


def log_outcomes(paths):
    rows = []
    for path in paths:
        if not os.path.exists(path):
            continue
        with open(path, encoding="utf-8") as fh:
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
                notes = cells[7] if len(cells) > 7 else ""
                if status in {"blocked", "failed", "skipped"} and (
                    len(notes.strip()) < 4 or EXCUSE.search(notes)
                ):
                    continue
                rows.append((norm(cells[1]), norm(cells[2]), status))
    return rows


data = load()

if cmd == "add":
    if len(argv) < 2:
        sys.exit("pending-apply: add needs a json file")
    incoming = json.load(open(argv[1], encoding="utf-8"))
    if not isinstance(incoming, list):
        sys.exit("pending-apply: expected a JSON array")
    have = {key(e) for e in data["entries"] if e.get("status") == "open"}
    added = 0
    for item in incoming:
        entry = {
            "company": item.get("company", ""),
            "title": item.get("title", ""),
            "url": item.get("url", ""),
            "reason": item.get("reason", ""),
            "fromRun": item.get("fromRun") or os.path.basename(os.path.dirname(argv[1])),
            "addedAt": datetime.now().astimezone().isoformat(timespec="seconds"),
            "status": "open",
        }
        if not entry["company"] and not entry["url"]:
            continue
        k = key(entry)
        if k in have:
            continue
        data["entries"].append(entry)
        have.add(k)
        added += 1
    save(data)
    print(f"pending-apply: added {added} entr{'y' if added == 1 else 'ies'}")
    sys.exit(0)

if cmd == "list":
    open_entries = [e for e in data["entries"] if e.get("status") == "open"]
    for e in open_entries:
        print(f"- {e.get('company','')} :: {e.get('title','')} :: {e.get('url','')}")
    sys.exit(0)

if cmd == "reconcile":
    paths = argv[1:]
    if not paths:
        paths = sorted(
            os.path.join(repo, "reports", "applications", n)
            for n in os.listdir(os.path.join(repo, "reports", "applications"))
            if n.endswith(".md")
        )[-3:]
    rows = log_outcomes(paths)
    removed = 0
    for entry in data["entries"]:
        if entry.get("status") != "open":
            continue
        c, t = norm(entry.get("company")), norm(entry.get("title"))
        for lc, lt, _status in rows:
            company_ok = not c or not lc or c in lc or lc in c
            title_ok = (
                not t or not lt or t == lt
                or t.startswith(lt + " ") or lt.startswith(t + " ")
            )
            if company_ok and title_ok:
                entry["status"] = "done"
                removed += 1
                break
    save(data)
    print(f"pending-apply: reconciled {removed} entr{'y' if removed == 1 else 'ies'}")
    sys.exit(0)

if cmd == "clear":
    target = argv[1] if len(argv) > 1 else "all"
    if target == "all":
        data["entries"] = []
    else:
        data["entries"] = [e for e in data["entries"] if key(e) != target and e.get("url") != target]
    save(data)
    print("pending-apply: queue updated")
    sys.exit(0)

sys.exit(f"pending-apply: unknown command {cmd}")
PY
exit $?
