#!/bin/zsh
# Regression test for the report publisher's artifact allowlist.
# All Git repositories, reports, cache files and logs are disposable fixtures.
set -eu

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/job-hunter-publish-test.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT INT TERM HUP

command -v git >/dev/null 2>&1 || { print -u2 -- "git is required"; exit 2; }
command -v jq >/dev/null 2>&1 || { print -u2 -- "jq is required"; exit 2; }

FIXTURE="$TMP_DIR/project"
REMOTE="$TMP_DIR/report-remote.git"
SEED="$TMP_DIR/seed"
CACHE="$TMP_DIR/cache/report-repo"
SOURCE="$TMP_DIR/source"
CHECKOUT="$TMP_DIR/checkout"
mkdir -p "$FIXTURE/.opencode/scripts" "$SOURCE/nested" "$SEED"

cp "$ROOT/.opencode/scripts/report-publish.sh" "$FIXTURE/.opencode/scripts/report-publish.sh"
cat > "$FIXTURE/.opencode/scripts/schedule-expiry.sh" <<'STUB'
#!/bin/zsh
exit 0
STUB
chmod +x "$FIXTURE/.opencode/scripts/"*.sh

git init --bare --initial-branch=main "$REMOTE" >/dev/null
git -C "$SEED" init --initial-branch=main >/dev/null
git -C "$SEED" config user.name "Job Hunter Test"
git -C "$SEED" config user.email "job-hunter-test@example.invalid"
print -r -- "fixture" > "$SEED/README.md"
git -C "$SEED" add README.md
git -C "$SEED" commit -m "seed report remote" >/dev/null
git -C "$SEED" remote add origin "$REMOTE"
git -C "$SEED" push -u origin main >/dev/null
git --git-dir="$REMOTE" symbolic-ref HEAD refs/heads/main

cat > "$FIXTURE/job-hunter.config.json" <<JSON
{"common":{"reportRepo":"$REMOTE"}}
JSON

print -r -- "# Run report" > "$SOURCE/report.md"
print -r -- "Example job description" > "$SOURCE/nested/jd.txt"
print -r -- '{"attempts":[]}' > "$SOURCE/nested/fields.json"
print -r -- '{"version":1}' > "$SOURCE/nested/cover-letter.json"
print -r -- "PDF fixture" > "$SOURCE/nested/letter.pdf"
print -r -- "temporary helper" > "$SOURCE/.step2.py"
mkdir -p "$SOURCE/audit"
print -r -- "private trace" > "$SOURCE/audit/trace.json"
print -r -- "application log" > "$SOURCE/application.log"
print -r -- "unrelated notes" > "$SOURCE/notes.txt"
print -r -- "screenshot" > "$SOURCE/nested/screenshot.png"
print -r -- "hidden data" > "$SOURCE/nested/.private"

JOB_HUNTER_CONFIG="$FIXTURE/job-hunter.config.json" \
JOB_HUNTER_REPORT_CACHE="$CACHE" \
JOB_HUNTER_PUBLISH_LOG="$TMP_DIR/publish.log" \
JOB_HUNTER_GIT_NAME="Job Hunter Test" \
JOB_HUNTER_GIT_EMAIL="job-hunter-test@example.invalid" \
  "$FIXTURE/.opencode/scripts/report-publish.sh" "$SOURCE" "reports/2026-12-12/run-1200"

git clone --quiet "$REMOTE" "$CHECKOUT"
EXPECTED=(
  "2026-12-12/run-1200/report.md"
  "2026-12-12/run-1200/nested/jd.txt"
  "2026-12-12/run-1200/nested/fields.json"
  "2026-12-12/run-1200/nested/cover-letter.json"
  "2026-12-12/run-1200/nested/letter.pdf"
)
for path in "${EXPECTED[@]}"; do
  [ -f "$CHECKOUT/reports/$path" ] || { print -u2 -- "expected report artifact missing: $path"; exit 1; }
done

UNEXPECTED=(
  "2026-12-12/run-1200/.step2.py"
  "2026-12-12/run-1200/audit/trace.json"
  "2026-12-12/run-1200/application.log"
  "2026-12-12/run-1200/notes.txt"
  "2026-12-12/run-1200/nested/screenshot.png"
  "2026-12-12/run-1200/nested/.private"
)
for path in "${UNEXPECTED[@]}"; do
  [ ! -e "$CHECKOUT/reports/$path" ] || { print -u2 -- "unexpected non-report artifact published: $path"; exit 1; }
done

actual="$(find "$CHECKOUT/reports" -type f | sed "s#^$CHECKOUT/reports/##" | sort)"
expected="$(printf '%s\n' "${EXPECTED[@]}" | sort)"
[ "$actual" = "$expected" ] || {
  print -u2 -- "published file set differs from allowlist"
  print -u2 -- "actual:\n$actual"
  print -u2 -- "expected:\n$expected"
  exit 1
}

print -r -- "PASS: publisher copied only the five allowed report artifact paths."
