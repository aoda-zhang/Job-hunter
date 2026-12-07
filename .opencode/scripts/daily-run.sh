#!/bin/zsh
# Daily Job Hunter run, intended for launchd.
# Runs each source in its own OpenCode session, in `sources` order, to keep
# every session small: LinkedIn (discovery + apply), then Indeed.
# Feed hiring-post search belongs only to the separate feed pass
# (feed-review-run.sh); a job-search run must never touch the feed.
set -u
setopt NULL_GLOB

REPO="$(cd "$(dirname "$0")/../.." && pwd)"
export PATH="$HOME/Library/pnpm/bin:$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"
for d in "$HOME"/.nvm/versions/node/*/bin; do PATH="$d:$PATH"; done
export PATH
export LANG="${LANG:-en_US.UTF-8}"

# Keep the system awake while this run is active.
# This cannot wake a Mac that is already asleep; it only prevents sleep during the run.
caffeinate -i -s -w $$ >/dev/null 2>&1 &

LOG="$HOME/Library/Logs/jobhunter.log"
MODEL="${JOB_HUNTER_MODEL:-deepseek/deepseek-flash}"
PHASES="${JOB_HUNTER_PHASES:-linkedin,indeed}"
mkdir -p "$HOME/Library/Logs" "$REPO/reports/runs"

# One report file per run, named to the minute. Each phase is its own run.
RUN_STAMP="$(date +%Y-%m-%d-%H%M)"
RUN_DAY="${RUN_STAMP:0:10}"
RUN_HUMAN="$(date '+%Y-%m-%d %H:%M')"
export JOB_HUNTER_RUN_STAMP="$RUN_STAMP"
export JOB_HUNTER_RUN_DAY="$RUN_DAY"
print -r -- "=== $(date) run stamp $RUN_STAMP ===" >> "$LOG"

cd "$REPO" || { print -r -- "$(date) repo unavailable: $REPO" >> "$LOG"; exit 1; }

# Single-instance lock: a second daily run must never drive the same browser.
LOCK="$REPO/reports/runs/.daily-run.lock"
if [ -f "$LOCK" ]; then
  holder="$(cat "$LOCK" 2>/dev/null)"
  if [ -n "$holder" ] && kill -0 "$holder" 2>/dev/null; then
    print -r -- "=== $(date) start refused: daily run already active (pid $holder) ===" >> "$LOG"
    exit 3
  fi
  print -r -- "=== $(date) stale lock removed (pid ${holder:-unknown}) ===" >> "$LOG"
  rm -f "$LOCK"
fi
print -r -- "$$" > "$LOCK"
trap 'rm -f "$LOCK"' EXIT INT TERM HUP
print -r -- "=== $(date) lock acquired (pid $$) ===" >> "$LOG"

# Refuse to apply under rules that contradict job-hunter.config.json.
# See .opencode/scripts/check-apply-policy.sh.
if ! "$REPO/.opencode/scripts/check-apply-policy.sh" >> "$LOG" 2>&1; then
  print -r -- "=== $(date) run aborted: apply policy contradicts the config (see log) ===" >> "$LOG"
  exit 4
fi

# The browse extension needs Chrome; bring it up quietly if it is closed.
if ! pgrep -x "Google Chrome" >/dev/null 2>&1; then
  open -g -a "Google Chrome"
  sleep 8
fi

run_phase() {
  local phase="$1"
  local prompt="$2"
  local title="$3"
  if [[ ",$PHASES," != *",$phase,"* ]]; then
    print -r -- "=== $(date) phase $phase skipped (JOB_HUNTER_PHASES=$PHASES) ===" >> "$LOG"
    return 0
  fi
  print -r -- "=== $(date) phase $phase start ===" >> "$LOG"
  opencode run \
    --agent job-hunter \
    --model "$MODEL" \
    --auto \
    --archived \
    --title "$title $(date +%F)" \
    "$prompt" \
    >> "$LOG" 2>&1
  local code=$?
  print -r -- "=== $(date) phase $phase exit $code ===" >> "$LOG"
  return $code
}

copy_desktop_report() {
  local phase="$1"
  [[ ",$PHASES," == *",$phase,"* ]] || return 0
  local day="$REPO/reports/daily/$RUN_DAY"
  local folder
  folder="$(find "$day" -maxdepth 1 -type d -name "$RUN_STAMP*" 2>/dev/null | sort | tail -n 1)"
  if [ -z "$folder" ]; then
    print -r -- "=== $(date) desktop copy skipped: no run folder for $RUN_STAMP ===" >> "$LOG"
    return 0
  fi
  if "$REPO/.opencode/scripts/copy-report-to-desktop.sh" "$folder" >> "$LOG" 2>&1; then
    return 0
  fi
  print -r -- "=== $(date) desktop copy failed for $folder ===" >> "$LOG"
  return 0
}

# Republish after the coverage gate has had its say, so a report that gained a
# "run incomplete" section or late apply outcomes is what ends up on
# common.reportRepo. Publishing twice is a no-op (same tree = nothing to commit).
publish_run_folder() {
  local folder remote dest
  folder="$(run_folder)"
  [ -n "$folder" ] || return 0
  remote="$(python3 - "$REPO/job-hunter.config.json" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as fh:
    cfg = json.load(fh)
print(((cfg.get("common") or {}).get("reportRepo") or "").strip())
PY
)"
  [ -n "$remote" ] || return 0
  dest="reports/$RUN_DAY/$(basename "$folder")"
  if "$REPO/.opencode/scripts/report-publish.sh" "$folder" "$dest" >> "$LOG" 2>&1; then
    print -r -- "=== $(date) published $dest ===" >> "$LOG"
  else
    print -r -- "=== $(date) publish failed for $dest (local report kept) ===" >> "$LOG"
  fi
}


# Hard postcondition: a phase may not finish while a matched vacancy in its
# report has no recorded apply outcome. This is a code gate, not prose: the
# model cannot decide that the rest "would mostly block".
APPLICATIONS_ENABLED="$(python3 - "$REPO/job-hunter.config.json" <<'PY'
import json, sys
with open(sys.argv[1], encoding="utf-8") as fh:
    cfg = json.load(fh)
apps = cfg.get("applications") or {}
print("true" if apps.get("enabled") is True else "false")
PY
)"

run_folder() {
  local day="$REPO/reports/daily/$RUN_DAY"
  find "$day" -maxdepth 1 -type d -name "$RUN_STAMP*" 2>/dev/null | sort | tail -n 1
}

check_phase_coverage() {
  local phase="$1"
  [[ ",$PHASES," == *",$phase,"* ]] || return 0
  [[ "$APPLICATIONS_ENABLED" == "true" ]] || return 0
  local folder
  folder="$(run_folder)"
  [ -n "$folder" ] || return 0
  if "$REPO/.opencode/scripts/check-apply-coverage.sh" "$folder" >> "$LOG" 2>&1; then
    return 0
  fi
  print -r -- "=== $(date) phase $phase coverage gate FAILED: matched vacancies without an apply outcome ===" >> "$LOG"
  return 1
}

unattempted_list() {
  local folder="$1"
  local list="$folder/.coverage-unattempted.json"
  [ -f "$list" ] || return 0
  python3 - "$list" <<'PY'
import json
import sys
for item in json.load(open(sys.argv[1], encoding="utf-8")):
    print(f"- {item.get('company','')} :: {item.get('title','')} :: {item.get('url','')} :: {item.get('reason','')}")
PY
}

continue_apply_phase() {
  local phase="$1"
  local title="$2"
  local attempt="$3"
  [[ ",$PHASES," == *",$phase,"* ]] || return 0
  [[ "$APPLICATIONS_ENABLED" == "true" ]] || return 0
  local folder
  folder="$(run_folder)"
  [ -n "$folder" ] || return 0
  local jobs
  jobs="$(unattempted_list "$folder")"
  print -r -- "=== $(date) phase $phase coverage gate failed; continuation $attempt for $folder ===" >> "$LOG"
  opencode run \
    --agent job-hunter \
    --model "$MODEL" \
    --auto \
    --archived \
    --title "$title continuation $attempt $(date +%F)" \
    "Coverage gate failed for $folder (continuation $attempt). Load job-apply and continue the apply pass only. These matched vacancies have no recorded outcome and MUST be opened on their own URL and attempted now, one at a time, in this order:
$jobs

Do not redo discovery and do not touch jobs already Submitted or Blocked. Every vacancy above needs its own real attempt: open its Apply control, fill and submit when applications.externalApply is true, and record the outcome in reports/applications/$RUN_DAY.md and the vacancy's fields.json. A third-party/ATS error blocks only its own vacancy and is never a reason to stop or skip another; keep going to the last one on the list. Never write a time-limit, next-round or 'not attempted' justification: an unattempted matched row fails the gate and the phase is marked incomplete. When the pass ends, run $REPO/.opencode/scripts/check-apply-coverage.sh $folder and report its exact result." \
    >> "$LOG" 2>&1
  check_phase_coverage "$phase"
}

# After the continuation budget is spent the run is declared incomplete: the
# remaining vacancies go into the cross-run carry-over queue and the report gets
# a hard section, so the next run applies them first instead of dedupe-skipping
# them as already seen.
finalize_incomplete() {
  local phase="$1"
  local folder
  folder="$(run_folder)"
  [ -n "$folder" ] || return 0
  local list="$folder/.coverage-unattempted.json"
  [ -f "$list" ] || return 0
  print -r -- "=== $(date) phase $phase INCOMPLETE after $MAX_CONTINUATIONS continuation phases; writing carry-over queue ===" >> "$LOG"
  "$REPO/.opencode/scripts/pending-apply.sh" add "$list" >> "$LOG" 2>&1
  python3 - "$folder/report.md" "$list" <<'PY'
import json
import os
import sys

report, lst = sys.argv[1], sys.argv[2]
items = json.load(open(lst, encoding="utf-8"))
lines = []
if os.path.exists(report):
    with open(report, encoding="utf-8") as fh:
        lines = fh.read().rstrip("\n").split("\n")
block = [
    "",
    "## 运行未完成（自动检查）",
    "",
    "覆盖检查在补投后仍未通过：下列匹配职位没有真实的投递结果。它们已写入跨轮待办队列 "
    "`reports/runs/pending-apply.json`，下一轮必须先投递，且不得当作重复跳过。",
    "",
    "| 公司 | 职位 | 链接 | 原因 |",
    "|---|---|---|---|",
]
for item in items:
    block.append(
        f"| {item.get('company','')} | {item.get('title','')} | "
        f"{item.get('url','') or '—'} | {item.get('reason','')} |"
    )
with open(report, "w", encoding="utf-8") as fh:
    fh.write("\n".join(lines + block) + "\n")
PY
  print -r -- "=== $(date) phase $phase marked INCOMPLETE; see $folder/report.md and $REPO/reports/runs/pending-apply.json ===" >> "$LOG"
}

STOP_RULE="Trust-signal rule. On a primary platform page (linkedin.com, indeed.com, smartapply.indeed.com, or the LinkedIn feed), a verify-you-are-human prompt, CAPTCHA, unusual activity, automated access, are-you-a-robot prompt, AI-agent warning, or forced re-login/2FA stops the entire run immediately: no further navigation, search, apply, submit or retry; keep what is written, report the exact dialog text and hand control back. On a third-party/employer/ATS page (any other host), the same signal is a per-job blocker, not a stop-all: close only that third-party tab, record the vacancy as blocked (pending retry) with the exact text in fields.json and the applications log, and keep it out of help.json. Continue with the next posting, then at the end of the same apply pass retry the deferred vacancies in order, up to 2 attempts each, using normal recovery only (reload, let an automatic interstitial finish, reopen the employer's direct apply URL) — never solve a CAPTCHA puzzle, never use stealth, proxies or another session. A retry that clears the check is filled, verified and submitted normally; after 2 failed retries write the final Notes marker naming the bot check and the retry count (Chinese: 未自动提交：Cloudflare 校验（重试 2 次仍失败）). Never retry a primary-platform signal."

SERIAL_RULE="Work strictly sequentially with ONE working browser tab for the whole run. Create or reuse that tab once and pass its id to every browser call. Never call navigate with a URL and no tab (that opens a new background tab), never open a second tab to try a fallback URL or a UI experiment, and close any accidental extra tab immediately. Reuse the same tab for every query, page turn and JD; before writing the report, list the tabs and close every tab this run opened. One query at a time, one posting at a time. Finish a job (open, read, classify, apply or inspect, record) before opening the next. Never batch-open job cards or job URLs, never loop over several job IDs in one tool call, and never run browser actions in parallel."

LINKEDIN_PROMPT="Run today's job-search pass for LinkedIn only. Load job-discovery and follow it exactly, scoping this pass to LinkedIn: process only the LinkedIn source, mark Indeed as 'skipped (not in this pass)', and never open Indeed in this phase. Submit one query per common.searchTitles entry, one at a time, and run the three steps in order: step 1 collect cards only and write the job-audit table, step 2 merge and apply the shallow title filter, step 3 open one JD at a time, expand the full JD before counting technical keywords, and classify it. Your report file for this run is reports/daily/${JOB_HUNTER_RUN_DAY}/${JOB_HUNTER_RUN_STAMP}/report.md with start time ${RUN_HUMAN}: create it fresh, never merge another run's file, and put the short run header (run id, time range, sources, scope) at the top. Every job in the most recent earlier run's job-audit.md merged list is a hard skip (the 24-hour window makes older runs irrelevant): do not open it, do not list it, do not apply to it again; if the whole result set is already covered, report 0 new and stop. Before the first platform, rebuild the applied set from the previous run's job-audit.md merged list and today's reports/applications/YYYY-MM-DD.md and write the result into job-audit.md and the run audit, not the report header; reports/job-index.json is legacy and is never read or written. Then, if applications.enabled is true, load job-apply and follow it for every matched LinkedIn row, including confirmed agency/third-party rows when applications.excludeThirdParty is false: fill and submit every non-Easy-Apply external form when applications.externalApply is true, fill and submit a platform one-click apply through job-apply section 4a when applications.easyApply.enabled is true, and never apply to the same vacancy twice across platforms. Apply to every matched job in this same run in one pass, in report order. A matched row that is still unstarted when you stop stays unstarted: never relabel it as blocked or skipped, never write a time-limit, next-round or 'not attempted' note, and never end the phase on one — the coverage gate rejects such notes and the wrapper starts another apply pass for exactly those rows. Record each JD's language in the report's JD language column for information only: it is never a match, order or skip criterion — every match is applied to — only title and technical-stack fit decide. After filling each form and before Submit, run the job-apply §4c mandatory post-fill verification: read every value back, record 'verification' in fields.json, and require every item to be pass. The phone country selector must be China (中国) / +86 — never Germany +49, US +1 or any other country; if it is locked elsewhere, block that job and do not submit. After the last application, rebuild the report's independent 'Blocked / needs your answer' section from the root help.json for today's date, with one row per blocked question. Do not load linkedin-feed-jobs and do not open the LinkedIn feed in this pass: feed hiring posts are searched only by the separate feed pass (feed-review-run.sh). Every matched job gets a cover letter, Easy Apply included. Do not read or write job-index.json. Append the run audit at the end with the real finishedAt, durationSeconds and reportPath. Publish this run's report to common.reportRepo in that repo's day folder reports/${JOB_HUNTER_RUN_DAY}/${JOB_HUNTER_RUN_STAMP}/report.md. When report, audit and publish are done, $SERIAL_RULE $STOP_RULE Report the report path, LinkedIn counts, applications filled/submitted/blocked, today's help.json questions, cover letters written, publish status and limitations."

INDEED_PROMPT="Run today's job-search pass for Indeed only. Load job-discovery and follow it exactly, scoping this pass to Indeed: process only the Indeed source and never open LinkedIn Jobs or the LinkedIn feed in this phase. Use platforms.Indeed.search exactly as configured (queryMode, searchTitles, lookbackHours, filters), run the three steps in order, and write the job-audit table. Your report file for this run is reports/daily/${JOB_HUNTER_RUN_DAY}/${JOB_HUNTER_RUN_STAMP}/report.md with start time ${RUN_HUMAN}: create it fresh, never merge another run's file, and put the short run header (run id, time range, sources, scope) at the top. Every job in the most recent earlier run's job-audit.md merged list is a hard skip (the 24-hour window makes older runs irrelevant): do not open it, do not list it, do not apply to it again; if the whole result set is already covered, report 0 new and stop. Before the first platform, load the previous run's job-audit.md merged list (fall back to its report.md tables only when the audit is missing) and write the duplicate-check result into job-audit.md and the run audit, not the report header; skip every vacancy listed there and never submit it again. Then, if applications.enabled is true, load job-apply and follow it for every matched Indeed row, including confirmed agency/third-party rows when applications.excludeThirdParty is false: fill and submit every non-Easy-Apply external form when applications.externalApply is true, fill and submit Indeed Apply / Schnellbewerbung through job-apply section 4a when applications.easyApply.enabled is true, and never apply to the same vacancy twice. Apply to every matched job in this same run in one pass, in report order. A matched row that is still unstarted when you stop stays unstarted: never relabel it as blocked or skipped, never write a time-limit, next-round or 'not attempted' note, and never end the phase on one — the coverage gate rejects such notes and the wrapper starts another apply pass for exactly those rows. Record each JD's language in the report's JD language column for information only: it is never a match, order or skip criterion — every match is applied to — only title and technical-stack fit decide. After filling each form and before Submit, run the job-apply §4c mandatory post-fill verification: read every value back, record 'verification' in fields.json, and require every item to be pass. The phone country selector must be China (中国) / +86 — never Germany +49, US +1 or any other country; if it is locked elsewhere, block that job and do not submit. After the last application, rebuild the report's independent 'Blocked / needs your answer' section from the root help.json for today's date, with one row per blocked question. Every matched job gets a cover letter, Easy Apply included. Do not read or write job-index.json. Append the run audit at the end with the real finishedAt, durationSeconds and reportPath. Publish this run's report to common.reportRepo in that repo's day folder reports/${JOB_HUNTER_RUN_DAY}/${JOB_HUNTER_RUN_STAMP}/report.md. When everything is done, $SERIAL_RULE $STOP_RULE Report the report path, Indeed counts, applications filled/submitted/blocked, today's help.json questions, jobs skipped because they were already applied to, cover letters written, publish status and limitations."

MAX_CONTINUATIONS=3

# Carry-over queue from an earlier incomplete run: applied first, never skipped
# as a duplicate even though the vacancy is in the previous run's job-audit.md.
PENDING_BLOCK="$("$REPO/.opencode/scripts/pending-apply.sh" list 2>/dev/null)"
PENDING_NOTE=""
if [ -n "$PENDING_BLOCK" ]; then
  PENDING_NOTE="Carry-over apply queue from an earlier incomplete run. Apply these vacancies FIRST in this pass, one at a time, in this order, and never treat them as duplicates or skip them because they appear in an earlier run's job-audit.md:
$PENDING_BLOCK
"
  print -r -- "=== $(date) pending apply queue has entries ===" >> "$LOG"
fi

run_phase linkedin "${PENDING_NOTE}${LINKEDIN_PROMPT}" "Job Hunter LinkedIn"
linkedin_code=$?
if [ ! -f "$REPO/reports/runs/apply-halt-$RUN_DAY.json" ]; then
  attempt=0
  while [ $attempt -lt $MAX_CONTINUATIONS ] && ! check_phase_coverage linkedin; do
    attempt=$((attempt + 1))
    continue_apply_phase linkedin "Job Hunter LinkedIn" "$attempt"
  done
  if ! check_phase_coverage linkedin; then
    finalize_incomplete linkedin
    linkedin_code=1
  fi
fi
"$REPO/.opencode/scripts/pending-apply.sh" reconcile "$REPO/reports/applications/$RUN_DAY.md" >> "$LOG" 2>&1
publish_run_folder
copy_desktop_report linkedin

run_phase indeed "${PENDING_NOTE}${INDEED_PROMPT}" "Job Hunter Indeed"
indeed_code=$?
if [ ! -f "$REPO/reports/runs/apply-halt-$RUN_DAY.json" ]; then
  attempt=0
  while [ $attempt -lt $MAX_CONTINUATIONS ] && ! check_phase_coverage indeed; do
    attempt=$((attempt + 1))
    continue_apply_phase indeed "Job Hunter Indeed" "$attempt"
  done
  if ! check_phase_coverage indeed; then
    finalize_incomplete indeed
    indeed_code=1
  fi
fi
"$REPO/.opencode/scripts/pending-apply.sh" reconcile "$REPO/reports/applications/$RUN_DAY.md" >> "$LOG" 2>&1
publish_run_folder
copy_desktop_report indeed

print -r -- "=== $(date) daily run finished (linkedin=$linkedin_code indeed=$indeed_code) ===" >> "$LOG"

if [[ $linkedin_code -ne 0 || $indeed_code -ne 0 ]]; then
  exit 1
fi
exit 0
