#!/bin/zsh
# form-fill.sh — build the profile from job-hunter.config.json and run form-fill.js
#
# Usage:  .opencode/scripts/form-fill.sh <tab-id> [job-folder]
#
#   tab-id      the browse tab id the application form is open in
#   job-folder  optional; when given, that vacancy's cover-letter PDF is added
#               to the profile as cover_letter_file so a cover-letter upload
#               field can be reported with the right path
#
# It prints the JSON report from form-fill.js. It never clicks Submit.
set -u
setopt NULL_GLOB

REPO="$(cd "$(dirname "$0")/../.." && pwd)"
CONFIG="${JOB_HUNTER_CONFIG:-$REPO/job-hunter.config.json}"
TAB="${1:-}"
FOLDER="${2:-}"

if [ -z "$TAB" ]; then
  print -u2 -- "usage: form-fill.sh <tab-id> [job-folder]"
  exit 2
fi
if [ ! -f "$CONFIG" ]; then
  print -u2 -- "form-fill: config not found: $CONFIG"
  exit 2
fi

TMP="$(mktemp "${TMPDIR:-/tmp}/form-fill.XXXXXX.js")"
trap 'rm -f "$TMP"' EXIT

python3 "$REPO/.opencode/scripts/build_form_profile.py" "$CONFIG" "$REPO/.opencode/scripts/form-fill.js" "$TMP" "$FOLDER" || exit $?
browse execute --file "$TMP" --tab "$TAB" --timeoutMs=180000
