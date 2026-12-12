#!/bin/zsh
# Regression test for the apply-coverage gate.
#
# Guards these failure modes:
#   - A matched vacancy that was never opened, or a status justified only by a
#     time-limit / next-round excuse, must fail the gate.
#   - A blocked row based on one page snapshot must fail when the §4e scan shows
#     a normal guest form is available.
#   - Read-only external inspection is accepted only when externalApply=false
#     and its routing/timestamp evidence is complete.
#   - A saved JD is required only when a cover letter is configured or exposed.
#
# Real blocked/submitted rows with evidence must pass.
# Usage: test-coverage-guard.sh
set -u

REPO="$(cd "$(dirname "$0")/../.." && pwd)"
TMP_DIR="$(mktemp -d)"
FIXTURE_REPO="$TMP_DIR/repo"
GATE="$FIXTURE_REPO/.opencode/scripts/check-apply-coverage.sh"
DAY="2000-01-01"
RUN="$FIXTURE_REPO/reports/daily/$DAY/$DAY-0000"
FOLDER="$RUN/TestCo-Senior-Frontend-Developer"
APPLOG="$FIXTURE_REPO/reports/applications/$DAY.md"
TEST_CONFIG="$FIXTURE_REPO/job-hunter.config.json"
mkdir -p "$FIXTURE_REPO/.opencode/scripts"
cp "$REPO/.opencode/scripts/check-apply-coverage.sh" "$GATE"
export JOB_HUNTER_CONFIG="$TEST_CONFIG"

cleanup() {
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT INT TERM

fail=0

write_config() {  # $1 = externalApply Boolean, $2 = isNeededCover Boolean
  cat > "$TEST_CONFIG" <<EOF
{
  "applications": {"externalApply": $1},
  "common": {"isNeededCover": $2}
}
EOF
}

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
 "first_name": "Example",
 "last_name": "Candidate",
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

mkdir -p "$RUN" "$FIXTURE_REPO/reports/applications"
: > "$APPLOG"
write_folder
write_config true false

# 1. Never opened: a matched vacancy with no apply attempt.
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


# 10. A verified read-only external inspection is complete when externalApply=false.
write_config false false
: > "$APPLOG"
rm -f "$FOLDER/jd.txt" "$FOLDER/cover-letter.json"
cat > "$FOLDER/fields.json" <<'EOF'
{
 "applyType": "external",
 "applyStatus": "inspected",
 "applyForm": "inspected",
 "applyInspectedAt": "2000-01-01T10:00:00+00:00",
 "applyUrl": "https://example.test/job/1/apply",
 "applyChannel": "Test ATS",
 "coverLetterField": false,
 "applyNote": "externalApply false; read-only inspection only"
}
EOF
printf '| 1 | TestCo | Senior Frontend Developer | TestCo | Inspected | 10:00 | [Open](https://example.test/job/1) | externalApply false; read-only inspection only |\n' >> "$APPLOG"
write_report "Inspected" "未自动提交：外部表单只读检查"
run_case "verified external inspection passes without a JD when no letter is needed" 0

# 11. An Inspected label without a timestamp is not verified evidence.
: > "$APPLOG"
sed '/applyInspectedAt/d' "$FOLDER/fields.json" > "$FOLDER/fields.tmp"
mv "$FOLDER/fields.tmp" "$FOLDER/fields.json"
printf '| 1 | TestCo | Senior Frontend Developer | TestCo | Inspected | 10:00 | [Open](https://example.test/job/1) | externalApply false; read-only inspection only |\n' >> "$APPLOG"
write_report "Inspected" "未自动提交：外部表单只读检查"
run_case "inspection without timestamp is rejected" 1

# 12. If the form exposes a cover-letter field, the complete JD must be archived.
: > "$APPLOG"
cat > "$FOLDER/fields.json" <<'EOF'
{
 "applyType": "external",
 "applyStatus": "inspected",
 "applyForm": "inspected",
 "applyInspectedAt": "2000-01-01T10:00:00+00:00",
 "applyUrl": "https://example.test/job/1/apply",
 "applyChannel": "Test ATS",
 "coverLetterField": true,
 "applyNote": "externalApply false; read-only inspection only"
}
EOF
printf '| 1 | TestCo | Senior Frontend Developer | TestCo | Inspected | 10:00 | [Open](https://example.test/job/1) | externalApply false; read-only inspection only |\n' >> "$APPLOG"
write_report "Inspected" "未自动提交：外部表单只读检查"
run_case "cover-letter field without archived JD is rejected" 1

# 13. The same inspection passes once its JD is archived.
printf 'complete job description\n' > "$FOLDER/jd.txt"
run_case "cover-letter field with archived JD passes" 0

# 14. Inspected is not an application outcome when externalApply=true.
write_config true false
run_case "read-only inspection is rejected when externalApply is enabled" 1

# 15. A real application does not need jd.txt when no cover letter is configured or exposed.
: > "$APPLOG"
rm -f "$FOLDER/jd.txt" "$FOLDER/cover-letter.json"
write_fields "submitted" "confirmation page verified" '[]'
printf '| 1 | TestCo | Senior Frontend Developer | TestCo | Submitted | 10:00 | [Open](https://example.test/job/1) | confirmation page verified |\n' >> "$APPLOG"
write_report "已提交" "Application submitted"
run_case "submitted application without cover letter does not require JD archive" 0

# 16. When common.isNeededCover=true, every matched row requires its JD archive.
write_config true true
run_case "configured cover letter without archived JD is rejected" 1

exit $fail
