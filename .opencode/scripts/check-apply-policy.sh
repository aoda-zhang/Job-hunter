#!/bin/zsh
# Validate application switches and preserve mandatory application safety gates.
set -u
setopt NULL_GLOB

REPO="$(cd "$(dirname "$0")/../.." && pwd)"
CONFIG="${JOB_HUNTER_CONFIG:-$REPO/job-hunter.config.json}"

if [ ! -f "$CONFIG" ]; then
  print -u2 -- "apply-policy: config not found: $CONFIG"
  exit 2
fi

python3 - "$CONFIG" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as fh:
    config = json.load(fh)

applications = config.get("applications") or {}
common = config.get("common") or {}
obsolete = []
if "easyApply" in applications:
    obsolete.append("applications.easyApply")
if "excludeThirdParty" in applications:
    obsolete.append("applications.excludeThirdParty")
if "thirdPartyPostings" in common:
    obsolete.append("common.thirdPartyPostings")
if obsolete:
    raise SystemExit("apply-policy: remove obsolete config keys: " + ", ".join(obsolete))
if "enabled" in applications:
    raise SystemExit("apply-policy: remove obsolete config key: applications.enabled (apply always runs after discovery)")
if not isinstance(applications.get("externalApply"), bool):
    raise SystemExit("apply-policy: applications.externalApply must be a boolean")
print(
    "apply-policy check: "
    f"externalApply={str(applications['externalApply']).lower()} (apply runs after every discovery)"
)
PY
[ $? -eq 0 ] || exit 2

POLICY_DOC="$REPO/.opencode/skills/job-apply/references/application-policy.md"
FORM_DOC="$REPO/.opencode/skills/job-apply/references/form-handling.md"
AGENT_DOC="$REPO/.opencode/agents/job-hunter.md"
DOCS=(
  "$REPO"/.opencode/agents/*.md
  "$REPO"/.opencode/skills/*/SKILL.md
  "$REPO"/.opencode/skills/*/references/*.md
)

for required in \
  "Every eligible JD is attempted; no inference-based skipping." \
  "Third-party errors are per job, never per run." \
  "Do not abandon matched vacancies because of volume or elapsed time." \
  ".opencode/scripts/check-apply-coverage.sh" \
  "Account creation and sign-in are allowed." \
  "applications.accountCreation"; do
  if ! grep -qF -- "$required" "$POLICY_DOC"; then
    print -u2 -- "apply-policy: application-policy reference is missing required rule: $required"
    exit 1
  fi
done

if ! grep -qF -- "## 4c. Mandatory post-fill verification" "$FORM_DOC"; then
  print -u2 -- "apply-policy: form-handling reference is missing mandatory post-fill verification"
  exit 1
fi

for required in \
  "Within this Discovery run, process English first, German second, then Other/Unknown" \
  "Scheduled Apply is bounded by the wrapper's continuation policy"; do
  if ! grep -qF -- "$required" "$AGENT_DOC"; then
    print -u2 -- "apply-policy: job-hunter agent is missing required execution rule: $required"
    exit 1
  fi
done

if grep -nE 'Never create an account|never create an account|abandoned: record .blocked: registration required.' "${DOCS[@]}"; then
  print -u2 -- "apply-policy: obsolete no-account-creation rule remains"
  exit 1
fi

if grep -nE 'applications\.easyApply\.enabled|applications\.excludeThirdParty|common\.thirdPartyPostings' "${DOCS[@]}"; then
  print -u2 -- "apply-policy: obsolete Easy Apply / third-party config gate remains"
  exit 1
fi

print -- "apply-policy: OK"
exit 0
