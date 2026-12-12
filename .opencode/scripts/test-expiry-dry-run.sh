#!/bin/zsh
# Regression test: --dry-run must not mutate the configured report cache.
set -u

REPO="$(cd "$(dirname "$0")/../.." && pwd)"
SCRIPT="$REPO/.opencode/scripts/expire-reports.sh"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT INT TERM

REMOTE="$TMP_DIR/remote.git"
WORK="$TMP_DIR/work"
CACHE="$TMP_DIR/cache"
MISSING_CACHE="$TMP_DIR/missing-cache"
CONFIG="$TMP_DIR/job-hunter.config.json"
LOG="$TMP_DIR/persistent-expiry.log"
OUTPUT="$TMP_DIR/dry-run.out"

git init --bare -b main "$REMOTE" >/dev/null
git init -b main "$WORK" >/dev/null
git -C "$WORK" config user.name "Job Hunter Test"
git -C "$WORK" config user.email "job-hunter-test@example.invalid"
mkdir -p "$WORK/reports/daily/2026-01-01"
printf 'published report\n' > "$WORK/reports/daily/2026-01-01/report.md"
printf '{"reports/daily/2026-01-01":1}\n' > "$WORK/.expiry.json"
printf '# report repository\n' > "$WORK/README.md"
git -C "$WORK" add -A
git -C "$WORK" commit -m "seed report repository" >/dev/null
git -C "$WORK" remote add origin "$REMOTE"
git -C "$WORK" push -u origin main >/dev/null 2>&1

git clone --quiet "$REMOTE" "$CACHE"
git -C "$CACHE" remote set-url origin "$TMP_DIR/original-origin.git"
printf '\nlocal cache modification\n' >> "$CACHE/README.md"
printf 'untracked sentinel\n' > "$CACHE/untracked-sentinel.txt"
mkdir "$CACHE.lock"
printf 'lock sentinel\n' > "$CACHE.lock/sentinel"

printf '{"common":{"reportRepo":"%s","reportExpiryHours":1,"reportExpiryMode":"purge-history"}}\n' "$REMOTE" > "$CONFIG"

before_file="$(shasum -a 256 "$CACHE/README.md" | awk '{print $1}')"
before_status="$(git -C "$CACHE" status --porcelain)"
before_origin="$(git -C "$CACHE" remote get-url origin)"
before_refs="$(git -C "$CACHE" for-each-ref --format='%(refname) %(objectname)' | sort)"
before_lock="$(cat "$CACHE.lock/sentinel")"
before_remote="$(git --git-dir="$REMOTE" rev-parse refs/heads/main)"

if ! TMPDIR="$TMP_DIR" JOB_HUNTER_CONFIG="$CONFIG" JOB_HUNTER_REPORT_CACHE="$CACHE" JOB_HUNTER_EXPIRE_LOG="$LOG" zsh "$SCRIPT" --dry-run > "$OUTPUT" 2>&1; then
  print -u2 -- "FAIL dry-run returned non-zero:"
  cat "$OUTPUT" >&2
  exit 1
fi
if ! grep -q "would expire 1 unit(s)" "$OUTPUT"; then
  print -u2 -- "FAIL dry-run did not report the expected expired unit:"
  cat "$OUTPUT" >&2
  exit 1
fi

after_file="$(shasum -a 256 "$CACHE/README.md" | awk '{print $1}')"
after_status="$(git -C "$CACHE" status --porcelain)"
after_origin="$(git -C "$CACHE" remote get-url origin)"
after_refs="$(git -C "$CACHE" for-each-ref --format='%(refname) %(objectname)' | sort)"
after_remote="$(git --git-dir="$REMOTE" rev-parse refs/heads/main)"

if [ "$before_file" != "$after_file" ] || [ "$before_status" != "$after_status" ] || [ "$before_origin" != "$after_origin" ] || [ "$before_refs" != "$after_refs" ] || [ "$before_remote" != "$after_remote" ]; then
  print -u2 -- "FAIL dry-run changed the configured cache or remote state"
  exit 1
fi
if [ ! -f "$CACHE/untracked-sentinel.txt" ] || [ "$(cat "$CACHE.lock/sentinel")" != "$before_lock" ]; then
  print -u2 -- "FAIL dry-run removed an untracked or lock sentinel"
  exit 1
fi
if [ -e "$LOG" ] || [ -e "$CACHE.lock/pid" ]; then
  print -u2 -- "FAIL dry-run wrote a persistent log or lock file"
  exit 1
fi
print -r -- "ok   existing cache, origin, refs, lock and remote remain unchanged"

if ! TMPDIR="$TMP_DIR" JOB_HUNTER_CONFIG="$CONFIG" JOB_HUNTER_REPORT_CACHE="$MISSING_CACHE" JOB_HUNTER_EXPIRE_LOG="$LOG" zsh "$SCRIPT" --dry-run > "$OUTPUT" 2>&1; then
  print -u2 -- "FAIL dry-run with a missing cache returned non-zero:"
  cat "$OUTPUT" >&2
  exit 1
fi
if [ -e "$MISSING_CACHE" ] || [ -e "$MISSING_CACHE.lock" ] || [ -e "$LOG" ]; then
  print -u2 -- "FAIL dry-run created the configured cache, lock or persistent log"
  exit 1
fi
if [ "$before_remote" != "$(git --git-dir="$REMOTE" rev-parse refs/heads/main)" ]; then
  print -u2 -- "FAIL dry-run changed remote history"
  exit 1
fi
print -r -- "ok   missing cache stays absent; remote history remains unchanged"
