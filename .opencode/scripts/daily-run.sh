#!/bin/zsh
# Daily Job Hunter run, intended for launchd.
# Runs each source in its own OpenCode session, in `sources` order, to keep
# every session small: LinkedIn (discovery + apply), then Indeed.
set -u
setopt NULL_GLOB

REPO="$(cd "$(dirname "$0")/../.." && pwd)"
export PATH="$HOME/Library/pnpm/bin:$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"
for d in "$HOME"/.nvm/versions/node/*/bin; do PATH="$d:$PATH"; done
export PATH
export LANG="${LANG:-en_US.UTF-8}"

# An OpenCode self-update restarts the background service (reason=version-mismatch)
# and sends SIGTERM to every running session, which kills this run with
# "Error: Transport: ECONNRESET". A scheduled run must never trigger or take part
# in an upgrade; keep scheduled runs isolated from service restarts.
export OPENCODE_DISABLE_AUTOUPDATE=1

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
  local role="${4:-$phase}"
  local halt_file="$REPO/reports/runs/apply-halt-$phase-$RUN_DAY.json"
  if [[ ",$PHASES," != *",$phase,"* ]]; then
    print -r -- "=== $(date) phase $phase/$role skipped (JOB_HUNTER_PHASES=$PHASES) ===" >> "$LOG"
    return 0
  fi
  if [ -f "$halt_file" ]; then
    print -r -- "=== $(date) phase $phase/$role skipped: platform halt file present ===" >> "$LOG"
    return 0
  fi
  print -r -- "=== $(date) phase $phase/$role start ===" >> "$LOG"
  # The agent branches on this: a discovery session must stop before applying.
  export JOB_HUNTER_PHASE="$role"
  export JOB_HUNTER_PLATFORM="$phase"
  opencode run \
    --agent job-hunter \
    --model "$MODEL" \
    --auto \
    --archived \
    --title "$title $(date +%F)" \
    "$prompt" \
    >> "$LOG" 2>&1
  local code=$?
  unset JOB_HUNTER_PHASE JOB_HUNTER_PLATFORM
  print -r -- "=== $(date) phase $phase/$role exit $code ===" >> "$LOG"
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
# Apply always follows a completed discovery; there is no on/off switch.

# Apply-phase budget. One audit-triggered retry round, then at most one
# coverage continuation if the audit did not fire. Cost is bounded on purpose:
# a run that still leaves rows unattempted is reported as incomplete.
MAX_CONTINUATIONS="${JOB_HUNTER_MAX_CONTINUATIONS:-1}"
AUDIT_ENABLED="${JOB_HUNTER_AUDIT:-true}"

run_folder() {
  local day="$REPO/reports/daily/$RUN_DAY"
  find "$day" -maxdepth 1 -type d -name "$RUN_STAMP*" 2>/dev/null | sort | tail -n 1
}

check_phase_coverage() {
  local phase="$1"
  [[ ",$PHASES," == *",$phase,"* ]] || return 0
  [ -f "$REPO/reports/runs/apply-halt-$phase-$RUN_DAY.json" ] && return 0
  local folder
  folder="$(run_folder)"
  [ -n "$folder" ] || return 0
  if "$REPO/.opencode/scripts/check-apply-coverage.sh" "$folder" >> "$LOG" 2>&1; then
    return 0
  fi
  print -r -- "=== $(date) phase $phase coverage gate FAILED: matched vacancies without an apply outcome ===" >> "$LOG"
  return 1
}

run_trace_audit() {
  local folder="$1"
  local since="$2"
  if [ "$AUDIT_ENABLED" != "true" ]; then
    print -r -- "=== $(date) trace audit disabled (JOB_HUNTER_AUDIT=$AUDIT_ENABLED) ===" >> "$LOG"
    return 0
  fi
  print -r -- "=== $(date) trace audit start ($folder) ===" >> "$LOG"
  python3 "$REPO/.opencode/scripts/audit-run-trace.py" "$folder" \
    --since "$since" --until "$(date +%s)" --repo "$REPO" >> "$LOG" 2>&1
  local code=$?
  print -r -- "=== $(date) trace audit exit $code ===" >> "$LOG"
  return $code
}

audit_triggered() {
  local file="$1/audit/trace.json"
  [ -f "$file" ] || return 1
  python3 - "$file" <<'PY'
import json
import sys
try:
    data = json.load(open(sys.argv[1], encoding="utf-8"))
except Exception:
    sys.exit(1)
print("true" if data.get("triggered") else "false")
PY
}

retry_thin_phase() {
  local phase="$1"
  local title="$2"
  [ -f "$REPO/reports/runs/apply-halt-$phase-$RUN_DAY.json" ] && return 0
  local folder
  folder="$(run_folder)"
  [ -n "$folder" ] || return 0
  local list="$folder/audit/retry.json"
  [ -s "$list" ] || return 0
  local jobs
  jobs="$(python3 - "$list" <<'PY'
import json
import sys
for row in json.load(open(sys.argv[1], encoding="utf-8")):
    print("- %s :: %s :: %s :: %s" % (row.get("company", ""), row.get("title", ""), row.get("url", ""), row.get("reason", "")))
PY
)"
  [ -n "$jobs" ] || return 0
  print -r -- "=== $(date) phase $phase trace-audit retry (1 round) ===" >> "$LOG"
  export JOB_HUNTER_PHASE=apply
  export JOB_HUNTER_PLATFORM="$phase"
  opencode run \
    --agent job-hunter \
    --model "$MODEL" \
    --auto \
    --archived \
    --title "$title Audit Retry $(date +%F)" \
    "The independent trace audit found that these matched vacancies were recorded as blocked without a real attempt on their own page:
$jobs

This is the single audit retry round. Reconcile each vacancy with its allowed apply channel in this order: attempt platform one-click forms; attempt employer/ATS forms only when applications.externalApply is true. When externalApply is false, retain discovery's read-only inspection as the final outcome and do not reopen or fill that form. For an eligible attempt, find the real apply control by waiting for render, scrolling and enumerating every link/button and iframe (job-apply §4e). Do not treat the earlier blocked note as evidence and do not borrow another vacancy's outcome. If the page truly has no application form or is a real wall, record the §4e scan numbers in that vacancy's fields.json attempts[] (applyControls, formFields, waitedMs) and keep it blocked with the exact on-screen text. Do not touch rows already submitted and do not search for new jobs. Update this run's report and reports/applications/$RUN_DAY.md, then run $REPO/.opencode/scripts/check-apply-coverage.sh $folder and report its exact result." \
    >> "$LOG" 2>&1
  local code=$?
  unset JOB_HUNTER_PHASE JOB_HUNTER_PLATFORM
  print -r -- "=== $(date) phase $phase trace-audit retry exit $code ===" >> "$LOG"
  return $code
}

mark_incomplete() {
  local folder="$1"
  local phase="$2"
  local list="$folder/.coverage-unattempted.json"
  [ -f "$list" ] || return 0
  python3 - "$folder/report.md" "$list" "$REPO/job-hunter.config.json" "$phase" <<'PY'
import json
import sys

report, lst, cfg, phase = sys.argv[1:5]
try:
    lang = (json.load(open(cfg, encoding="utf-8")).get("common") or {}).get("preferredReportLanguage") or "English"
except Exception:
    lang = "English"
try:
    rows = json.load(open(lst, encoding="utf-8"))
except Exception:
    rows = []
if not rows or not report:
    sys.exit(0)
chinese = lang.lower().startswith("ch")
title = "## 运行未完成（自动检查）" if chinese else "## Run incomplete (automated check)"
intro = (
    "以下匹配岗位在本轮结束时仍没有真实投递结果（覆盖检查，%s 阶段）：" % phase
    if chinese
    else "These matched vacancies had no real apply outcome when the %s phase ended (coverage check):" % phase
)
with open(report, "a", encoding="utf-8") as fh:
    fh.write("\n" + title + "\n\n" + intro + "\n\n")
    for row in rows:
        fh.write("- %s :: %s :: %s :: %s\n" % (row.get("company", ""), row.get("title", ""), row.get("url", ""), row.get("reason", "")))
PY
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
  [ -f "$REPO/reports/runs/apply-halt-$phase-$RUN_DAY.json" ] && return 0
  [[ ",$PHASES," == *",$phase,"* ]] || return 0
  local folder
  folder="$(run_folder)"
  [ -n "$folder" ] || return 0
  local jobs
  jobs="$(unattempted_list "$folder")"
  print -r -- "=== $(date) phase $phase coverage gate failed; continuation $attempt for $folder ===" >> "$LOG"
  export JOB_HUNTER_PHASE=apply
  export JOB_HUNTER_PLATFORM="$phase"
  opencode run \
    --agent job-hunter \
    --model "$MODEL" \
    --auto \
    --archived \
    --title "$title continuation $attempt $(date +%F)" \
    "Coverage gate failed for $folder (continuation $attempt). Load job-apply and continue the apply pass only. These matched vacancies have no recorded outcome and MUST be opened on their own URL and attempted now, one at a time, in this order:
$jobs

Do not redo discovery and do not touch jobs already Submitted or Blocked. Every eligible vacancy above needs its own real attempt: platform one-click forms are always processed; employer/ATS forms are opened and filled only when applications.externalApply is true. When externalApply is false, retain the verified read-only inspection and do not reopen the external form. Record each outcome in reports/applications/$RUN_DAY.md and the vacancy's fields.json. A third-party/ATS error blocks only its own vacancy and is never a reason to stop or skip another; keep going to the last one on the list. Never write a time-limit, next-round or 'not attempted' justification: an unattempted matched row fails the gate and the phase is marked incomplete. When the pass ends, run $REPO/.opencode/scripts/check-apply-coverage.sh $folder and report its exact result." \
    >> "$LOG" 2>&1
  unset JOB_HUNTER_PHASE JOB_HUNTER_PLATFORM
  check_phase_coverage "$phase"
}

STOP_RULE="Trust-signal rule. On a primary platform page (linkedin.com, indeed.com, smartapply.indeed.com), a verify-you-are-human prompt, CAPTCHA, unusual activity, automated access, are-you-a-robot prompt, AI-agent warning, or forced re-login/2FA halts only the current platform for the rest of the day: stop all navigation, search, apply, submit and retry on that platform; record reports/runs/apply-halt-<platform>-${RUN_DAY}.json with scope platform, the exact text, URL and reason; do not revisit that platform today. If another platform is selected, continue its independent workflow. On a third-party/employer/ATS page (any other host), the same signal is a per-job blocker: close only that third-party tab, record the vacancy as blocked (pending retry) with the exact text in fields.json and the applications log, and keep it out of help.json. Continue with the next posting, then at the end of the same apply pass retry deferred vacancies in order, up to 2 attempts each, using normal recovery only — never solve a CAPTCHA puzzle, use stealth, proxies or another session. A retry that clears the check is filled, verified and submitted normally; after 2 failed retries write the final Notes marker in common.preferredReportLanguage. Never retry a primary-platform signal."

SERIAL_RULE="Work strictly sequentially with ONE working browser tab for the whole run. Create or reuse that tab once and pass its id to every browser call. Never call navigate with a URL and no tab (that opens a new background tab), never open a second tab to try a fallback URL or a UI experiment, and close any accidental extra tab immediately. Reuse the same tab for every query, page turn and JD; before writing the report, list the tabs and close every tab this run opened. One query at a time, one posting at a time. Finish a job (open, read, classify, apply or inspect, record) before opening the next. Never batch-open job cards or job URLs, never loop over several job IDs in one tool call, and never run browser actions in parallel."

LINKEDIN_DISCOVERY_PROMPT="Run only the LinkedIn DISCOVERY phase (JOB_HUNTER_PHASE=discovery). Load job-discovery and follow its SKILL.md and references as the source of truth. Scope this pass to LinkedIn only; mark Indeed skipped and do not open it. Use configured search titles, filters, lookback, dedupe and matching rules. Create this run's report at reports/daily/${JOB_HUNTER_RUN_DAY}/${JOB_HUNTER_RUN_STAMP}/report.md with start time ${RUN_HUMAN}; never merge it with another run. Do not fill, upload or submit applications and do not publish in discovery. Save matched jobs and generate/archive vacancy-specific cover letters only as configured by the skills. Append the discovery run-audit entry and stop. $SERIAL_RULE $STOP_RULE Report the report path, LinkedIn counts, matched count, cover letters written and limitations."
LINKEDIN_APPLY_PROMPT="Run only the LinkedIn APPLY phase (JOB_HUNTER_PHASE=apply). Do not search, run discovery or create a report. Read reports/daily/${JOB_HUNTER_RUN_DAY}/${JOB_HUNTER_RUN_STAMP}/report.md and today's reports/applications/${JOB_HUNTER_RUN_DAY}.md, then load job-apply and follow its SKILL.md and references as the source of truth for every matched LinkedIn row in report order, including confirmed agency/third-party rows. Respect applications.externalApply: process one-click forms always, submit employer/ATS forms only when externalApply is true, and retain verified read-only Inspected outcomes when it is false. Never apply twice across platforms and do not click Save. Update the report, application log and run audit; run the coverage gate until it passes. Publish this run's report to common.reportRepo at reports/${JOB_HUNTER_RUN_DAY}/${JOB_HUNTER_RUN_STAMP}/report.md when configured. $SERIAL_RULE $STOP_RULE Report counts, applications filled/submitted/blocked, help.json questions, publish status and limitations."

INDEED_DISCOVERY_PROMPT="Run only the Indeed DISCOVERY phase (JOB_HUNTER_PHASE=discovery). Load job-discovery and follow its SKILL.md and references as the source of truth. Scope this pass to Indeed only; do not open LinkedIn Jobs. Use platforms.Indeed.search, queryMode, lookbackHours and filters exactly as configured. Create this run's report at reports/daily/${JOB_HUNTER_RUN_DAY}/${JOB_HUNTER_RUN_STAMP}/report.md with start time ${RUN_HUMAN}; never merge it with another run. Do not fill, upload or submit applications and do not publish in discovery. Save matched jobs and generate/archive vacancy-specific cover letters only as configured by the skills. Append the discovery run-audit entry and stop. $SERIAL_RULE $STOP_RULE Report the report path, Indeed counts, matched count, cover letters written and limitations."
INDEED_APPLY_PROMPT="Run only the Indeed APPLY phase (JOB_HUNTER_PHASE=apply). Do not search, run discovery or create a report. Read reports/daily/${JOB_HUNTER_RUN_DAY}/${JOB_HUNTER_RUN_STAMP}/report.md and today's reports/applications/${JOB_HUNTER_RUN_DAY}.md, then load job-apply and follow its SKILL.md and references as the source of truth for every matched Indeed row in report order, including confirmed agency/third-party rows. Respect applications.externalApply: process Indeed one-click forms always, submit employer/ATS forms only when externalApply is true, and retain verified read-only Inspected outcomes when it is false. Never apply twice across platforms and do not click Save. Update the report, application log and run audit; run the coverage gate until it passes. Publish this run's report to common.reportRepo at reports/${JOB_HUNTER_RUN_DAY}/${JOB_HUNTER_RUN_STAMP}/report.md when configured. $SERIAL_RULE $STOP_RULE Report counts, applications filled/submitted/blocked, help.json questions, already-applied skips, publish status and limitations."

# The discovery session writes report.md at the very end. A CLI transport error
# (server restart, upgrade, network drop) kills the front-end while the
# server-side session often keeps working and finishes the same run minutes later.
# Waiting for the report instead of reading "0 matched" from a missing file is what
# keeps the apply phase alive when report generation outlasts the CLI connection.
report_ready() {
  local folder="$1"
  local report="$folder/report.md"
  [ -f "$report" ] || return 1
  python3 - "$report" <<'PY' || return 1
import re
import sys
text = open(sys.argv[1], encoding="utf-8").read()
sys.exit(0 if re.search(r"\|\s*(?:匹配|Matched|Matches)\s*\|\s*\d+\s*\|", text) else 1)
PY
  python3 "$REPO/.opencode/scripts/validate-job-audit.py" "$folder" >/dev/null 2>&1 || return 1
  return 0
}

wait_for_report() {
  local folder="$1"
  local timeout="${2:-900}"
  local waited=0
  [ -n "$folder" ] || return 1
  report_ready "$folder" && return 0
  # Nothing can be written into a folder that was never created; do not sit on it
  # for the full timeout, the session has to create the folder first.
  if [ ! -d "$folder" ] && [ "$timeout" -gt 120 ]; then
    timeout=120
  fi
  print -r -- "=== $(date) report not complete yet ($folder); waiting up to ${timeout}s (discovery CLI may have been restarted) ===" >> "$LOG"
  while [ "$waited" -lt "$timeout" ]; do
    sleep 10
    waited=$((waited + 10))
    if report_ready "$folder"; then
      print -r -- "=== $(date) report appeared after ${waited}s ===" >> "$LOG"
      return 0
    fi
  done
  print -r -- "=== $(date) report still missing after ${waited}s ===" >> "$LOG"
  return 1
}

report_matched() {
  local folder="$1"
  local report="$folder/report.md"
  [ -f "$report" ] || { print -r -- 0; return; }
  python3 - "$report" <<'PY'
import re
import sys
text = open(sys.argv[1], encoding="utf-8").read()
m = re.search(r"\|\s*(?:匹配|Matched|Matches)\s*\|\s*(\d+)\s*\|", text)
print(m.group(1) if m else 0)
PY
}

linkedin_code=0
indeed_code=0
if [[ ",$PHASES," == *",linkedin,"* ]]; then
run_phase linkedin "${LINKEDIN_DISCOVERY_PROMPT}" "Job Hunter LinkedIn Discovery" discovery
linkedin_code=$?
if [ -f "$REPO/reports/runs/apply-halt-linkedin-$RUN_DAY.json" ]; then
  print -r -- "=== $(date) phase linkedin/apply skipped: halt file present ===" >> "$LOG"
else
  folder="$(run_folder)"
  wait_for_report "$folder" "${JOB_HUNTER_REPORT_WAIT:-900}" || true
  matched="$(report_matched "$folder")"
  print -r -- "=== $(date) phase linkedin discovery matched=${matched:-0} ===" >> "$LOG"
  if [ -n "$folder" ] && [ -f "$folder/report.md" ] && report_ready "$folder" && [ "$linkedin_code" -ne 0 ]; then
    print -r -- "=== $(date) phase linkedin discovery CLI exited $linkedin_code but the report is complete; continuing with apply ===" >> "$LOG"
    linkedin_code=0
  fi
  if [ -z "$folder" ] || [ ! -f "$folder/report.md" ] || ! report_ready "$folder"; then
    print -r -- "=== $(date) phase linkedin incomplete: discovery wrote no complete report (exit $linkedin_code); apply phase not started ===" >> "$LOG"
    mark_incomplete "$folder" linkedin
    linkedin_code=1
  elif [ "${matched:-0}" -gt 0 ] 2>/dev/null; then
    apply_start="$(date +%s)"
    run_phase linkedin "${LINKEDIN_APPLY_PROMPT}" "Job Hunter LinkedIn Apply" apply
    apply_code=$?
    [ "$apply_code" -ne 0 ] && linkedin_code="$apply_code"
    folder="$(run_folder)"
    run_trace_audit "$folder" "$apply_start" || true
    attempt=0
    if [ -n "$folder" ] && [ "$(audit_triggered "$folder")" = "true" ]; then
      retry_thin_phase linkedin "Job Hunter LinkedIn"
      attempt=1
    fi
    while [ "$attempt" -lt "$MAX_CONTINUATIONS" ] && ! check_phase_coverage linkedin; do
      attempt=$((attempt + 1))
      continue_apply_phase linkedin "Job Hunter LinkedIn" "$attempt"
    done
    if ! check_phase_coverage linkedin; then
      print -r -- "=== $(date) phase linkedin incomplete: coverage gate still failing after $attempt continuation(s) ===" >> "$LOG"
      mark_incomplete "$folder" linkedin
      linkedin_code=1
    fi
  fi
fi
publish_run_folder
copy_desktop_report linkedin
else
  print -r -- "=== $(date) LinkedIn skipped (JOB_HUNTER_PHASES=$PHASES) ===" >> "$LOG"
fi

if [[ ",$PHASES," == *",indeed,"* ]]; then
run_phase indeed "${INDEED_DISCOVERY_PROMPT}" "Job Hunter Indeed Discovery" discovery
indeed_code=$?
if [ -f "$REPO/reports/runs/apply-halt-indeed-$RUN_DAY.json" ]; then
  print -r -- "=== $(date) phase indeed/apply skipped: halt file present ===" >> "$LOG"
else
  folder="$(run_folder)"
  wait_for_report "$folder" "${JOB_HUNTER_REPORT_WAIT:-900}" || true
  matched="$(report_matched "$folder")"
  print -r -- "=== $(date) phase indeed discovery matched=${matched:-0} ===" >> "$LOG"
  if [ -n "$folder" ] && [ -f "$folder/report.md" ] && report_ready "$folder" && [ "$indeed_code" -ne 0 ]; then
    print -r -- "=== $(date) phase indeed discovery CLI exited $indeed_code but the report is complete; continuing with apply ===" >> "$LOG"
    indeed_code=0
  fi
  if [ -z "$folder" ] || [ ! -f "$folder/report.md" ] || ! report_ready "$folder"; then
    print -r -- "=== $(date) phase indeed incomplete: discovery wrote no complete report (exit $indeed_code); apply phase not started ===" >> "$LOG"
    mark_incomplete "$folder" indeed
    indeed_code=1
  elif [ "${matched:-0}" -gt 0 ] 2>/dev/null; then
    apply_start="$(date +%s)"
    run_phase indeed "${INDEED_APPLY_PROMPT}" "Job Hunter Indeed Apply" apply
    apply_code=$?
    [ "$apply_code" -ne 0 ] && indeed_code="$apply_code"
    folder="$(run_folder)"
    run_trace_audit "$folder" "$apply_start" || true
    attempt=0
    if [ -n "$folder" ] && [ "$(audit_triggered "$folder")" = "true" ]; then
      retry_thin_phase indeed "Job Hunter Indeed"
      attempt=1
    fi
    while [ "$attempt" -lt "$MAX_CONTINUATIONS" ] && ! check_phase_coverage indeed; do
      attempt=$((attempt + 1))
      continue_apply_phase indeed "Job Hunter Indeed" "$attempt"
    done
    if ! check_phase_coverage indeed; then
      print -r -- "=== $(date) phase indeed incomplete: coverage gate still failing after $attempt continuation(s) ===" >> "$LOG"
      mark_incomplete "$folder" indeed
      indeed_code=1
    fi
  fi
fi
publish_run_folder
copy_desktop_report indeed
else
  print -r -- "=== $(date) Indeed skipped (JOB_HUNTER_PHASES=$PHASES) ===" >> "$LOG"
fi

print -r -- "=== $(date) daily run finished (linkedin=$linkedin_code indeed=$indeed_code) ===" >> "$LOG"

if [[ $linkedin_code -ne 0 || $indeed_code -ne 0 ]]; then
  exit 1
fi
exit 0
