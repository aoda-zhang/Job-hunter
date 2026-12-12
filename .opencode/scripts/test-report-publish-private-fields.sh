#!/bin/zsh
# Regression test: applicant form answers must remain local.
# The project, bare remote, cache, source and checkout are disposable fixtures.
set -eu

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/job-hunter-fields-private-test.XXXXXX")"
trap 'rm -rf "$TMP_DIR"' EXIT INT TERM HUP

command -v git >/dev/null 2>&1 || { print -u2 -- "git is required"; exit 2; }
command -v jq >/dev/null 2>&1 || { print -u2 -- "jq is required"; exit 2; }

FIXTURE="$TMP_DIR/project"
REMOTE="$TMP_DIR/report-remote.git"
SEED="$TMP_DIR/seed"
CACHE="$TMP_DIR/cache/report-repo"
SOURCE="$TMP_DIR/source"
CHECKOUT="$TMP_DIR/checkout"
mkdir -p "$FIXTURE/.opencode/scripts" "$SOURCE/nested" "$SEED/reports/2026-12-11/old-run"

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
print -r -- "# Existing report" > "$SEED/reports/2026-12-11/old-run/report.md"
cat > "$SEED/reports/2026-12-11/old-run/fields.json" <<'JSON'
{"first_name":"SYNTHETIC_OLD_NAME","email":"old-applicant@example.invalid","phone":"+49 111 222"}
JSON
git -C "$SEED" add .
git -C "$SEED" commit -m "seed prior report and applicant fields" >/dev/null
git -C "$SEED" remote add origin "$REMOTE"
git -C "$SEED" push -u origin main >/dev/null
git --git-dir="$REMOTE" symbolic-ref HEAD refs/heads/main

cat > "$FIXTURE/job-hunter.config.json" <<JSON
{"common":{"reportRepo":"$REMOTE"}}
JSON

print -r -- "# New public report" > "$SOURCE/report.md"
print -r -- "JD content" > "$SOURCE/nested/jd.txt"
print -r -- '{"version":1,"letter":"non-sensitive fixture"}' > "$SOURCE/nested/cover-letter.json"
print -r -- "PDF fixture" > "$SOURCE/nested/letter.pdf"
cat > "$SOURCE/nested/fields.json" <<'JSON'
{
  "first_name": "SYNTHETIC_APPLICANT_NAME",
  "last_name": "SYNTHETIC_APPLICANT_LAST",
  "email": "synthetic-applicant@example.invalid",
  "phone": "+49 123 456 789",
  "street_address": "SYNTHETIC_PRIVATE_ADDRESS",
  "salary_expectation": "SYNTHETIC_SCREENING_ANSWER",
  "verification": {"identity":"pass","answers":"pass"},
  "applyStatus": "Submitted"
}
JSON
cp "$SOURCE/nested/fields.json" "$TMP_DIR/fields.before.json"

JOB_HUNTER_CONFIG="$FIXTURE/job-hunter.config.json" \
JOB_HUNTER_REPORT_CACHE="$CACHE" \
JOB_HUNTER_PUBLISH_LOG="$TMP_DIR/publish.log" \
JOB_HUNTER_GIT_NAME="Job Hunter Test" \
JOB_HUNTER_GIT_EMAIL="job-hunter-test@example.invalid" \
  "$FIXTURE/.opencode/scripts/report-publish.sh" "$SOURCE" "reports/2026-12-12/new-run"

git clone --quiet "$REMOTE" "$CHECKOUT"
[ -f "$CHECKOUT/reports/2026-12-12/new-run/report.md" ] || { print -u2 -- "report Markdown missing"; exit 1; }
[ -f "$CHECKOUT/reports/2026-12-12/new-run/nested/jd.txt" ] || { print -u2 -- "JD text missing"; exit 1; }
[ -f "$CHECKOUT/reports/2026-12-12/new-run/nested/cover-letter.json" ] || { print -u2 -- "cover-letter JSON missing"; exit 1; }
[ -f "$CHECKOUT/reports/2026-12-12/new-run/nested/letter.pdf" ] || { print -u2 -- "PDF missing"; exit 1; }
[ -f "$CHECKOUT/reports/2026-12-11/old-run/report.md" ] || { print -u2 -- "existing public report removed"; exit 1; }

if find "$CHECKOUT/reports" -type f -name fields.json -print -quit | grep -q .; then
  print -u2 -- "fields.json remains in the published remote"
  exit 1
fi
for value in "SYNTHETIC_APPLICANT_NAME" "synthetic-applicant@example.invalid" "+49 123 456 789" "SYNTHETIC_PRIVATE_ADDRESS" "SYNTHETIC_SCREENING_ANSWER" "SYNTHETIC_OLD_NAME"; do
  if grep -R -F "$value" "$CHECKOUT/reports" >/dev/null 2>&1; then
    print -u2 -- "applicant value leaked into published reports: $value"
    exit 1
  fi
done
cmp "$SOURCE/nested/fields.json" "$TMP_DIR/fields.before.json" || { print -u2 -- "local fields.json changed"; exit 1; }

if JOB_HUNTER_CONFIG="$FIXTURE/job-hunter.config.json" \
   JOB_HUNTER_REPORT_CACHE="$CACHE" \
   JOB_HUNTER_PUBLISH_LOG="$TMP_DIR/publish.log" \
   "$FIXTURE/.opencode/scripts/report-publish.sh" "$SOURCE/nested/fields.json" "reports/fields.json"; then
  print -u2 -- "publisher accepted fields.json as a single-file source"
  exit 1
fi
if JOB_HUNTER_CONFIG="$FIXTURE/job-hunter.config.json" \
   JOB_HUNTER_REPORT_CACHE="$CACHE" \
   JOB_HUNTER_PUBLISH_LOG="$TMP_DIR/publish.log" \
   "$FIXTURE/.opencode/scripts/report-publish.sh" "$SOURCE/report.md" "reports/fields.json"; then
  print -u2 -- "publisher accepted fields.json as a destination"
  exit 1
fi

print -r -- "PASS: applicant fields stayed local; published report artifacts remain available."
