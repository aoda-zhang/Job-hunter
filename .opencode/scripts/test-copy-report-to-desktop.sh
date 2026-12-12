#!/bin/zsh
# Regression test for the Desktop report artifact allowlist.
# The project, source run, destination and config are all disposable fixtures.
set -eu

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/job-hunter-desktop-copy-test.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT INT TERM HUP

FIXTURE="$TMP_DIR/project"
RUN_DIR="$TMP_DIR/reports/daily/2026-12-12/2026-12-12-2300"
DESKTOP="$TMP_DIR/Desktop"
mkdir -p "$FIXTURE/.opencode/scripts" "$RUN_DIR/nested" "$RUN_DIR/audit" "$DESKTOP"

cp "$ROOT/.opencode/scripts/copy-report-to-desktop.sh" "$FIXTURE/.opencode/scripts/copy-report-to-desktop.sh"
chmod +x "$FIXTURE/.opencode/scripts/copy-report-to-desktop.sh"

cat > "$FIXTURE/job-hunter.config.json" <<JSON
{"common":{"report":{"desktopCopy":{"enabled":true,"afterHour":0,"directory":"$DESKTOP"}}}}
JSON

print -r -- "# Daily report" > "$RUN_DIR/report.md"
print -r -- "Job description" > "$RUN_DIR/nested/jd.txt"
print -r -- '{"attempts":[]}' > "$RUN_DIR/nested/fields.json"
print -r -- '{"version":1}' > "$RUN_DIR/nested/cover-letter.json"
print -r -- "PDF fixture" > "$RUN_DIR/nested/letter.pdf"
print -r -- "helper" > "$RUN_DIR/.step2.py"
print -r -- "trace" > "$RUN_DIR/audit/trace.json"
print -r -- "retry evidence" > "$RUN_DIR/audit/retry.json"
print -r -- "trace summary" > "$RUN_DIR/audit/trace.txt"
print -r -- "private application log" > "$RUN_DIR/application.log"
print -r -- "unrelated" > "$RUN_DIR/notes.txt"
print -r -- "image" > "$RUN_DIR/nested/screenshot.png"
print -r -- "hidden" > "$RUN_DIR/nested/.private"

"$FIXTURE/.opencode/scripts/copy-report-to-desktop.sh" "$RUN_DIR"

TARGET="$DESKTOP/JobHunter-2026-12-12-2300"
EXPECTED=(
  "report.md"
  "nested/jd.txt"
  "nested/fields.json"
  "nested/cover-letter.json"
  "nested/letter.pdf"
)
for path in "${EXPECTED[@]}"; do
  [ -f "$TARGET/$path" ] || { print -u2 -- "expected report artifact missing: $path"; exit 1; }
done

UNEXPECTED=(
  ".step2.py"
  "audit/trace.json"
  "audit/retry.json"
  "audit/trace.txt"
  "application.log"
  "notes.txt"
  "nested/screenshot.png"
  "nested/.private"
)
for path in "${UNEXPECTED[@]}"; do
  [ ! -e "$TARGET/$path" ] || { print -u2 -- "unexpected internal file copied to Desktop: $path"; exit 1; }
done

actual="$(find "$TARGET" -type f | sed "s#^$TARGET/##" | sort)"
expected="$(printf '%s\n' "${EXPECTED[@]}" | sort)"
[ "$actual" = "$expected" ] || {
  print -u2 -- "Desktop snapshot differs from the report allowlist"
  print -u2 -- "actual:\n$actual"
  print -u2 -- "expected:\n$expected"
  exit 1
}

print -r -- "PASS: Desktop snapshot contains only the five allowed report artifacts."
