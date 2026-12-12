#!/bin/zsh
# Isolated scheduler contract test. All reports, logs and helper commands are temporary.
set -eu

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/job-hunter-scheduler-test.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT INT TERM HUP

fail() {
  print -u2 -- "FAIL: $*"
  exit 1
}

run_case() {
  local name="$1"
  local phases="$2"
  local halt_platform="$3"
  local expected="$4"
  local preexisting="${5:-false}"
  local report_state="${6:-matched}"
  local expected_exit="${7:-0}"
  local discovery_exit="${8:-0}"
  local case_root="$TMP_DIR/$name"
  local project="$case_root/project"
  local home="$case_root/home"
  local bin="$home/.local/bin"
  local calls="$case_root/calls.log"

  mkdir -p "$project/.opencode/scripts" "$bin" "$home/Library/Logs" "$project/reports"
  cp "$ROOT/.opencode/scripts/daily-run.sh" "$project/.opencode/scripts/daily-run.sh"
  cp "$ROOT/.opencode/scripts/validate-job-audit.py" "$project/.opencode/scripts/validate-job-audit.py"
  print -r -- '{"common":{"reportRepo":""}}' > "$project/job-hunter.config.json"

  cat > "$project/.opencode/scripts/check-apply-policy.sh" <<'STUB'
#!/bin/sh
exit 0
STUB
  cat > "$project/.opencode/scripts/check-apply-coverage.sh" <<'STUB'
#!/bin/sh
exit 0
STUB
  cat > "$project/.opencode/scripts/audit-run-trace.py" <<'STUB'
#!/usr/bin/env python3
raise SystemExit(0)
STUB
  cat > "$project/.opencode/scripts/copy-report-to-desktop.sh" <<'STUB'
#!/bin/sh
exit 0
STUB
  chmod +x "$project/.opencode/scripts/"*

  cat > "$bin/caffeinate" <<'STUB'
#!/bin/sh
exit 0
STUB
  cat > "$bin/pgrep" <<'STUB'
#!/bin/sh
exit 0
STUB
  cat > "$bin/open" <<'STUB'
#!/bin/sh
exit 0
STUB
  cat > "$bin/opencode" <<'STUB'
#!/bin/sh
printf '%s/%s\n' "$JOB_HUNTER_PLATFORM" "$JOB_HUNTER_PHASE" >> "$CALL_LOG"
if [ "$JOB_HUNTER_PHASE" = "discovery" ]; then
  folder="reports/daily/$JOB_HUNTER_RUN_DAY/$JOB_HUNTER_RUN_STAMP"
  mkdir -p "$folder"
  if [ "$TEST_REPORT_STATE" = "missing" ]; then
    :
  elif [ "$TEST_REPORT_STATE" = "missing-audit" ]; then
    printf '| Matched | 1 |\n' > "$folder/report.md"
  elif [ "$TEST_REPORT_STATE" = "partial" ]; then
    printf '# Partial report\n' > "$folder/report.md"
  elif [ "$TEST_REPORT_STATE" = "zero" ]; then
    printf '| Matched | 0 |\n' > "$folder/report.md"
  else
    printf '| Matched | 1 |\n' > "$folder/report.md"
  fi
  if [ "$TEST_REPORT_STATE" != "partial" ] && [ "$TEST_REPORT_STATE" != "missing" ] && [ "$TEST_REPORT_STATE" != "missing-audit" ]; then
    if [ "$TEST_REPORT_STATE" = "zero" ]; then
      cards=0
      unique=0
      row=""
    else
      cards=1
      unique=1
      row="| 1 | Example GmbH | Frontend Engineer | [Open](https://example.com/jobs/1) | JavaScript Developer | sent to JD review |"
    fi
    cat > "$folder/job-audit.md" <<AUDIT
# Job audit

**Per-title table**
| Search title | Results | Pages | Cards | New after dedupe |
|---|---|---|---|---|
| JavaScript Developer | 1 result | 1 | $cards | $cards |

**Merged list**
| # | Company | Title | Link | Search titles | Status / reason |
|---|---|---|---|---|---|
$row

This run: 1 search titles · $cards cards · $unique unique · 0 removed by shallow filter

<!-- JOB_AUDIT_COMPLETE run_id=$JOB_HUNTER_RUN_STAMP titles=1 cards=$cards unique=$unique -->
AUDIT
  fi
  if [ "$TEST_HALT_PLATFORM" = "$JOB_HUNTER_PLATFORM" ]; then
    mkdir -p reports/runs
    printf '{"platform":"%s","scope":"platform"}\n' "$JOB_HUNTER_PLATFORM" > "reports/runs/apply-halt-$JOB_HUNTER_PLATFORM-$JOB_HUNTER_RUN_DAY.json"
  fi
fi
if [ "$JOB_HUNTER_PHASE" = "discovery" ] && [ "$TEST_DISCOVERY_EXIT" -ne 0 ]; then
  exit "$TEST_DISCOVERY_EXIT"
fi
exit 0
STUB
  chmod +x "$bin/"*

  : > "$calls"
  if [ "$preexisting" = "true" ]; then
    mkdir -p "$project/reports/runs"
    printf '{"platform":"%s","scope":"platform"}\n' "$halt_platform" > "$project/reports/runs/apply-halt-$halt_platform-$(date +%Y-%m-%d).json"
  fi
  local actual_exit=0
  (
    cd "$project"
    HOME="$home" \
    JOB_HUNTER_PHASES="$phases" \
    JOB_HUNTER_AUDIT=false \
    JOB_HUNTER_REPORT_WAIT=0 \
    TEST_REPORT_STATE="$report_state" \
    TEST_DISCOVERY_EXIT="$discovery_exit" \
    TEST_HALT_PLATFORM="$halt_platform" \
    CALL_LOG="$calls" \
    zsh "$project/.opencode/scripts/daily-run.sh"
  ) || actual_exit=$?
  [ "$actual_exit" -eq "$expected_exit" ] || fail "$name scheduler exit $actual_exit, expected $expected_exit"

  print -r -- "$expected" > "$case_root/expected.log"
  diff -u "$case_root/expected.log" "$calls" || fail "$name launched an unexpected phase sequence"
}

run_case "linkedin-only" "linkedin" "" $'linkedin/discovery\nlinkedin/apply'
run_case "indeed-only" "indeed" "" $'indeed/discovery\nindeed/apply'
run_case "both" "linkedin,indeed" "" $'linkedin/discovery\nlinkedin/apply\nindeed/discovery\nindeed/apply'
run_case "default" "" "" $'linkedin/discovery\nlinkedin/apply\nindeed/discovery\nindeed/apply'
run_case "linkedin-halt" "linkedin,indeed" "linkedin" $'linkedin/discovery\nindeed/discovery\nindeed/apply'
run_case "indeed-halt" "linkedin,indeed" "indeed" $'linkedin/discovery\nlinkedin/apply\nindeed/discovery'
run_case "linkedin-prehalt" "linkedin,indeed" "linkedin" $'indeed/discovery\nindeed/apply' "true"
run_case "indeed-prehalt" "linkedin,indeed" "indeed" $'linkedin/discovery\nlinkedin/apply' "true"
run_case "missing-report" "linkedin" "" "linkedin/discovery" "false" "missing" "1"
run_case "missing-audit" "linkedin" "" "linkedin/discovery" "false" "missing-audit" "1"
run_case "partial-report" "linkedin" "" "linkedin/discovery" "false" "partial" "1"
run_case "zero-match" "linkedin" "" "linkedin/discovery" "false" "zero" "0"
run_case "linkedin-transport-recovered" "linkedin" "" $'linkedin/discovery\nlinkedin/apply' "false" "matched" "0" "7"
run_case "indeed-transport-recovered" "indeed" "" $'indeed/discovery\nindeed/apply' "false" "matched" "0" "7"

print -r -- "PASS: source selection and platform-scoped halt fixtures."
