#!/bin/zsh
# Regression test for the apply-coverage gate.
#
# Guards the failure mode of 2026-12-07: a matched vacancy that was never
# opened, or a status justified only by "流程时间限制 / next round", must fail
# the gate. A real blocked/submitted row with evidence must pass.
#
# Usage: test-coverage-guard.sh
set -u

REPO="$(cd "$(dirname "$0")/../.." && pwd)"
GATE="$REPO/.opencode/scripts/check-apply-coverage.sh"
DAY="2000-01-01"
RUN="$REPO/reports/daily/$DAY/$DAY-0000"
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
  mkdir -p "$RUN/TestCo-Senior-Frontend-Developer"
  printf 'full jd text with React and TypeScript\n' > "$RUN/TestCo-Senior-Frontend-Developer/jd.txt"
  cat > "$RUN/TestCo-Senior-Frontend-Developer/cover-letter.json" <<'EOF'
{"company": "TestCo", "role": "Senior Frontend Developer"}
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

# 3. Real third-party blocker with a concrete note.
: > "$APPLOG"
printf '| 1 | TestCo | Senior Frontend Developer | TestCo | Blocked | 10:00 | [Open](https://example.test/job/1) | Personio apply requires login; no guest form reachable |\n' >> "$APPLOG"
write_report "受阻" "未自动提交：需要登录账号"
run_case "real blocker evidence passes" 0

# 4. Claimed submitted with no backing row.
: > "$APPLOG"
write_report "已提交" "确认 Application submitted"
run_case "submitted claim without evidence is rejected" 1

# 5. Submitted with a matching log row.
printf '| 1 | TestCo | Senior Frontend Developer | TestCo | Submitted | 10:00 | [Open](https://example.test/job/1) | confirmation "Application submitted"; CV uploaded |\n' >> "$APPLOG"
run_case "submitted with log evidence passes" 0

exit $fail
