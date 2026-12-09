#!/bin/zsh
# Verify the mandatory application workflow and coverage gates.
set -u
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
APPLY_DOC="$REPO/.opencode/skills/job-apply/SKILL.md"
AGENT_DOC="$REPO/.opencode/agents/job-hunter.md"

for required in \
  "Every eligible JD is attempted; no inference-based skipping." \
  "Third-party errors are per job, never per run." \
  "## 4a. Easy Apply / Quick Apply" \
  "## 4c. Mandatory post-fill verification" \
  "Phone country is always China" \
  "whenever the application form exposes **any** cover-letter field" \
  "Never fall back to another vacancy's PDF." \
  "A generic or cross-vacancy letter is a verification failure and there is no Submit." \
  ".opencode/scripts/check-apply-coverage.sh"; do
  if ! grep -qF -- "$required" "$APPLY_DOC"; then
    print -u2 -- "apply-policy: job-apply is missing required safety gate: $required"
    exit 1
  fi
done

for required in \
  "Every matched JD gets a real attempt; third-party errors are per job." \
  "The apply pass ends only when every matched vacancy has a recorded outcome"; do
  if ! grep -qF -- "$required" "$AGENT_DOC"; then
    print -u2 -- "apply-policy: job-hunter agent is missing per-vacancy apply gate: $required"
    exit 1
  fi
done

print -- "apply-policy: OK"
