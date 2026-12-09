#!/bin/zsh
# Regression test for the apply-coverage gate.
#
# Guards two failure modes:
#   2026-12-07: a matched vacancy that was never opened, or a status justified
#   only by "流程时间限制 / next round", must fail the gate.
#   2026-12-09: a "blocked" row produced by one snapshot of a portal page, with
#   a normal guest form one click away, must fail the gate. A no-form claim now
#   needs the §4e scan (applyControls=0, formFields=0) in attempts[].
#
# A real blocked/submitted row with evidence must pass.
#
# Usage: test-coverage-guard.sh
set -u

REPO="$(cd "$(dirname "$0")/../.." && pwd)"
GATE="$REPO/.opencode/scripts/check-apply-coverage.sh"
DAY="2000-01-01"
RUN="$REPO/reports/daily/$DAY/$DAY-0000"
FOLDER="$RUN/TestCo-Senior-Frontend-Developer"
APPLOG="$REPO/reports/applications/$DAY.md"

cleanup() {
  rm -rf "$REPO/reports/daily/$DAY"
  rm -f "$APPLOG"
}
trap cleanup EXIT INT TERM

fail=0

write_report() {  # $1 = form cell, $2 = notes
  cat > "$RUN/report.md" <<EOF
# 每日职位发现 — test

## LinkedIn 职位

| # | 公司 | 备注 | 申请表单 | 链接 | 行业 | 职位 | 城市 | JD 语言 | 匹配关键词 | 来源 |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | TestCo | $2 | $1 | [Open](https://example.test/job/1) | Test | Senior Frontend Developer | Berlin | German | React | LinkedIn |
EOF
}

write_folder() {
  mkdir -p "$FOLDER"
  printf 'full jd text with React and TypeScript\n' > "$FOLDER/jd.txt"
  cat > "$FOLDER/cover-letter.json" <<'EOF'
{"company": "TestCo", "role": "Senior Frontend Developer"}
EOF
}

write_fields() {  # $1 = applyStatus, $2 = attemptEvidence, $3 = attempts json
  cat > "$FOLDER/fields.json" <<EOF
{
 "first_name": "Qi",
 "last_name": "Zhang",
 "note": "$2",
 "applyStatus": "$1",
 "applyAttemptedAt": "2000-01-01T10:00:00+00:00",
 "attemptEvidence": "$2",
 "attempts": $3
}
EOF
}

run_case() {
  local name="$1" expect="$2"
  local out
  out="$("$GATE" "$RUN" 2>&1)"
  local code=$?
  if [ "$code" -eq "$expect" ]; then
    print -r -- "ok   $name (exit $code)"
  else
    print -r -- "FAIL $name: expected exit $expect, got $code"
    print -r -- "$out" | sed 's/^/     /'
    fail=1
  fi
}

rm -rf "$REPO/reports/daily/$DAY"
mkdir -p "$RUN" "$REPO/reports/applications"
: > "$APPLOG"
write_folder

# 1. Never opened: the exact 2026-12-07 defect.
write_report "未开始" "未自动提交：本轮未尝试（流程时间限制，下一轮继续）"
run_case "unstarted matched row is rejected" 1

# 2. Blocked, but the only "evidence" is an invented time limit.
write_report "受阻" "未自动提交：流程时间限制，下一轮继续"
printf '| 1 | TestCo | Senior Frontend Developer | TestCo | Blocked | 10:00 | [Open](https://example.test/job/1) | 流程时间限制，下一轮继续 |\n' >> "$APPLOG"
run_case "time-limit excuse is not evidence" 1

# 3. Real login wall, observed on the landing page, with an attempts trail.
: > "$APPLOG"
printf '| 1 | TestCo | Senior Frontend Developer | TestCo | Blocked | 10:00 | [Open](https://example.test/job/1) | applyUrl opened the ATS page; password field and Sign In shown, no guest link |\n' >> "$APPLOG"
write_report "受阻" "未自动提交：需要登录账号"
write_fields "blocked" "applyUrl opened the ATS page; password field and Sign In shown, no guest link" \
  '[{"at":"2000-01-01T10:00:00+00:00","url":"https://example.test/job/1/apply","action":"click","result":"Sign In form with password field"},{"at":"2000-01-01T10:00:05+00:00","url":"https://example.test/job/1/apply","action":"scan","applyControls":0,"formFields":2,"waitedMs":4000,"result":"only email+password inputs, no guest apply"}]'
run_case "real login-wall evidence passes" 0

# 4. "No application form" from a single glance: no scan numbers.
: > "$APPLOG"
printf '| 1 | TestCo | Senior Frontend Developer | TestCo | Blocked | 10:00 | [Open](https://example.test/job/1) | no application form or apply control on the job page |\n' >> "$APPLOG"
write_report "受阻" "未自动提交：职位页无申请表单"
write_fields "blocked" "no application form or apply control on the job page" \
  '[{"at":"2000-01-01T10:00:00+00:00","url":"https://example.test/job/1","action":"navigate","result":"job page loaded"}]'
run_case "no-form claim without the §4e scan is rejected" 1

# 5. Same claim, now backed by the discovery scan.
: > "$APPLOG"
printf '| 1 | TestCo | Senior Frontend Developer | TestCo | Blocked | 10:00 | [Open](https://example.test/job/1) | scanned all 14 links/buttons after 4s wait and full scroll; applyControls=0 formFields=0 |\n' >> "$APPLOG"
write_report "受阻" "未自动提交：职位页无申请表单"
write_fields "blocked" "scanned all 14 links/buttons after 4s wait and full scroll; applyControls=0 formFields=0" \
  '[{"at":"2000-01-01T10:00:00+00:00","url":"https://example.test/job/1","action":"scan","applyControls":0,"formFields":0,"waitedMs":4000,"result":"14 links/buttons enumerated, none matches apply/bewerb; no iframe"}]'
run_case "no-form claim with the §4e scan passes" 0

# 6. Generalisation from the previous vacancy at the same employer/ATS.
: > "$APPLOG"
printf '| 1 | TestCo | Senior Frontend Developer | TestCo | Blocked | 10:00 | [Open](https://example.test/job/1) | same portal as the previous TestCo job, blocked without opening |\n' >> "$APPLOG"
write_report "受阻" "未自动提交：同一招聘门户"
write_fields "blocked" "same portal as the previous TestCo job, blocked without opening" \
  '[{"at":"2000-01-01T10:00:00+00:00","url":"https://example.test/job/1","action":"navigate","result":"same portal as the previous vacancy"}]'
run_case "same-portal generalisation is rejected" 1

# 7. Blocked row with a plausible note but no attempts[] trail.
: > "$APPLOG"
printf '| 1 | TestCo | Senior Frontend Developer | TestCo | Blocked | 10:00 | [Open](https://example.test/job/1) | ATS page returned ERR_TOO_MANY_REDIRECTS twice |\n' >> "$APPLOG"
write_report "受阻" "未自动提交：重定向循环"
write_fields "blocked" "ATS page returned ERR_TOO_MANY_REDIRECTS twice" '[]'
run_case "blocked without attempts[] is rejected" 1

# 8. Claimed submitted with no backing row.
: > "$APPLOG"
rm -f "$FOLDER/fields.json"
write_report "已提交" "确认 Application submitted"
run_case "submitted claim without evidence is rejected" 1

# 9. Submitted with a matching log row.
printf '| 1 | TestCo | Senior Frontend Developer | TestCo | Submitted | 10:00 | [Open](https://example.test/job/1) | confirmation "Application submitted"; CV uploaded |\n' >> "$APPLOG"
run_case "submitted with log evidence passes" 0

exit $fail
