#!/bin/zsh
# Regression test for private report paths in the remote publisher.
# The remote, cache, source and project are all disposable fixtures.
set -eu

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/job-hunter-private-publish-test.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT INT TERM HUP

command -v git >/dev/null 2>&1 || { print -u2 -- "git is required"; exit 2; }
command -v jq >/dev/null 2>&1 || { print -u2 -- "jq is required"; exit 2; }

FIXTURE="$TMP_DIR/project"
REMOTE="$TMP_DIR/report-remote.git"
SEED="$TMP_DIR/seed"
CACHE="$TMP_DIR/cache/report-repo"
SOURCE="$TMP_DIR/source"
CHECKOUT="$TMP_DIR/checkout"
mkdir -p "$FIXTURE/.opencode/scripts" "$FIXTURE/reports/applications" "$FIXTURE/reports/runs" "$SOURCE" "$SEED"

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
mkdir -p "$SEED/reports/applications" "$SEED/reports/runs" "$SEED/reports/2026-12-11/old-run"
print -r -- "private application history" > "$SEED/reports/applications/2026-12-11.md"
print -r -- "private application details" > "$SEED/reports/applications/old.md"
print -r -- "internal run trace" > "$SEED/reports/runs/trace.md"
print -r -- '{"private":true}' > "$SEED/reports/runs/trace.json"
print -r -- "# Previous public report" > "$SEED/reports/2026-12-11/old-run/report.md"
git -C "$SEED" add .
git -C "$SEED" commit -m "seed private and public report paths" >/dev/null
git -C "$SEED" remote add origin "$REMOTE"
git -C "$SEED" push -u origin main >/dev/null
git --git-dir="$REMOTE" symbolic-ref HEAD refs/heads/main

cat > "$FIXTURE/job-hunter.config.json" <<JSON
{"common":{"reportRepo":"$REMOTE"}}
JSON

print -r -- "# New public report" > "$SOURCE/report.md"
JOB_HUNTER_CONFIG="$FIXTURE/job-hunter.config.json" \
JOB_HUNTER_REPORT_CACHE="$CACHE" \
JOB_HUNTER_PUBLISH_LOG="$TMP_DIR/publish.log" \
JOB_HUNTER_GIT_NAME="Job Hunter Test" \
JOB_HUNTER_GIT_EMAIL="job-hunter-test@example.invalid" \
  "$FIXTURE/.opencode/scripts/report-publish.sh" "$SOURCE" "reports/2026-12-12/new-run"

git clone --quiet "$REMOTE" "$CHECKOUT"
[ -f "$CHECKOUT/reports/2026-12-12/new-run/report.md" ] || { print -u2 -- "new report was not published"; exit 1; }
[ -f "$CHECKOUT/reports/2026-12-11/old-run/report.md" ] || { print -u2 -- "existing public report was removed"; exit 1; }
[ ! -e "$CHECKOUT/reports/applications" ] || { print -u2 -- "private application logs remain in remote"; exit 1; }
[ ! -e "$CHECKOUT/reports/runs" ] || { print -u2 -- "internal run files remain in remote"; exit 1; }

print -r -- "private source sentinel" > "$FIXTURE/reports/applications/private.md"
if JOB_HUNTER_CONFIG="$FIXTURE/job-hunter.config.json" \
   JOB_HUNTER_REPORT_CACHE="$CACHE" \
   JOB_HUNTER_PUBLISH_LOG="$TMP_DIR/publish.log" \
   "$FIXTURE/.opencode/scripts/report-publish.sh" "$FIXTURE/reports/applications" "reports/leak"; then
  print -u2 -- "publisher accepted reports/applications as a source"
  exit 1
fi
[ -f "$FIXTURE/reports/applications/private.md" ] || { print -u2 -- "local private source was changed"; exit 1; }

if JOB_HUNTER_CONFIG="$FIXTURE/job-hunter.config.json" \
   JOB_HUNTER_REPORT_CACHE="$CACHE" \
   JOB_HUNTER_PUBLISH_LOG="$TMP_DIR/publish.log" \
   "$FIXTURE/.opencode/scripts/report-publish.sh" "$FIXTURE/reports/runs" "reports/leak"; then
  print -u2 -- "publisher accepted reports/runs as a source"
  exit 1
fi
[ -d "$FIXTURE/reports/runs" ] || { print -u2 -- "local runs source was changed"; exit 1; }

ln -s "$FIXTURE/reports/applications" "$TMP_DIR/private-applications-link"
if JOB_HUNTER_CONFIG="$FIXTURE/job-hunter.config.json" \
   JOB_HUNTER_REPORT_CACHE="$CACHE" \
   JOB_HUNTER_PUBLISH_LOG="$TMP_DIR/publish.log" \
   "$FIXTURE/.opencode/scripts/report-publish.sh" "$TMP_DIR/private-applications-link" "reports/leak"; then
  print -u2 -- "publisher accepted a symlink to reports/applications"
  exit 1
fi

assert_private_destination_rejected() {
  local destination="$1"
  if env JOB_HUNTER_CONFIG="$FIXTURE/job-hunter.config.json" JOB_HUNTER_REPORT_CACHE="$CACHE" JOB_HUNTER_PUBLISH_LOG="$TMP_DIR/publish.log" "$FIXTURE/.opencode/scripts/report-publish.sh" "$SOURCE" "$destination"; then
    print -u2 -- "publisher accepted private destination: $destination"
    exit 1
  fi
}

assert_private_destination_rejected "reports/applications/leak"
assert_private_destination_rejected "reports/runs"
assert_private_destination_rejected "./reports/applications/leak"
assert_private_destination_rejected "reports//runs/leak"
assert_private_destination_rejected "reports///applications/leak"
assert_private_destination_rejected "reports/././applications/leak"
assert_private_destination_rejected "reports///./runs/leak"
assert_private_destination_rejected "reports/./runs/leak"
# The legacy report.md alias resolves to its parent and must be checked too.
assert_private_destination_rejected "reports/runs/leak/report.md"

print -r -- "single-file report" > "$TMP_DIR/single-report.md"
if env JOB_HUNTER_CONFIG="$FIXTURE/job-hunter.config.json" JOB_HUNTER_REPORT_CACHE="$CACHE" JOB_HUNTER_PUBLISH_LOG="$TMP_DIR/publish.log" "$FIXTURE/.opencode/scripts/report-publish.sh" "$TMP_DIR/single-report.md" "reports/applications/leak.md"; then
  print -u2 -- "publisher accepted a file destination under reports/applications"
  exit 1
fi

print -r -- "PASS: private report sources and destinations are rejected; old private paths are pruned."
