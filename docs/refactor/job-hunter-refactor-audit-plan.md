# Job Hunter — OpenCode Context Audit

## Goal

Reduce duplicated instructions and unnecessary context loaded during Job Hunter workflows.

This audit is limited to OpenCode Agents, Skills, their References, and prompts injected by the scheduled runner. Prefer deleting or consolidating repeated rules. Preserve current Discovery, Apply, reporting, safety, and user-config behavior.

Do not add features, redesign runtime architecture, expand test coverage, or change job-search behavior as part of this audit. Update a script only when it enforces duplicated documentation or injects duplicated prompt text.

## OpenCode loading model

Verified against the official OpenCode documentation:

- An Agent Markdown body becomes that Agent's system prompt.
- At each model step, OpenCode advertises permitted Skills by ID, name, and description.
- The full Skill body is added to the conversation only when the Agent loads that Skill.
- Supporting files beside a Skill are not loaded automatically. They enter context only when the Agent reads them.

Sources:
- https://opencode.ai/docs/agents
- https://opencode.ai/docs/skills
- https://opencode.ai/docs/instructions

## Current loading map

Repository state inspected on 2026-12-12 (main):

| File | Size | Loading behavior | Finding |
|---|---:|---|---|
| .opencode/agents/job-hunter.md | Before PR #35: 30.3 KB / 124 lines. After PR #35: about 2 KB / 38 lines | Agent system prompt whenever job-hunter is selected | PR #35 merged; now routes tasks and keeps phase boundaries/config/global rules instead of copying Skill procedures. |
| .opencode/skills/job-discovery/SKILL.md | 16.4 KB / 97 lines | Loaded on Discovery tasks | Already points to stage References, but repeats rules from the Agent and some stage documents. |
| .opencode/skills/job-apply/SKILL.md | Before PR #36: 73.6 KB / 434 lines. PR #36: about 18.6 KB / 110 lines | Skill body loads when Apply starts; References load only when read | PR #36 modularizes procedures into ten conditional References; the always-loaded Skill body is about 75% smaller. |
| .opencode/skills/cover-letter/SKILL.md | 11.4 KB / 164 lines | Loaded when Cover Letter work starts | Calls itself an index but repeats P1/P2/P3 rules that also live in References and renderer logic. |
| .opencode/skills/company-research/SKILL.md | 3.2 KB / 59 lines | Loaded only for company/interview research | No significant cross-file duplication found in this pass. |
| .opencode/skills/report-cleanup/SKILL.md | 3.5 KB / 85 lines | Loaded only for report cleanup | Separate, task-specific workflow; no significant duplication found in this pass. |

### Discovery References

job-discovery already uses stage-specific files:

- step-1-collect.md — 5.3 KB
- step-2-merge-filter.md — 6.2 KB
- step-3-jd-review.md — 15.0 KB
- linkedin.md — 8.2 KB
- indeed.md — 11.1 KB
- daily-report-format.md — 29.4 KB
- job-index-and-audit.md — 7.7 KB

Keep this on-demand structure. Read platform, stage, report, and audit references only when their corresponding step needs them.

### Other context sources

- daily-run.sh invokes opencode run --agent job-hunter separately for Discovery and Apply phases. Each phase therefore starts a new session; the scheduled flow does not need both Skill bodies in one session.
- Before PR #35, the runner appended long SERIAL_RULE and STOP_RULE text to all four platform/phase prompts and repeated Apply rules in continuation prompts. PR #35 merged and removed those duplicate prompt blocks.
- Before PR #35, check-apply-policy.sh required some Apply rules to appear in both the Agent and job-apply/SKILL.md, enforcing duplication. PR #35 removed the Agent-copy requirement; PR #36 updates validation to check the authoritative Apply References.
- opencode.json has no instructions array. No root AGENTS.md was found. The scheduled runner explicitly selects job-hunter.

## Confirmed findings

### CTX-01 — Primary Agent duplicates workflow instructions

**Evidence:** Before PR #35, the Agent repeated Discovery, Apply, form, report, and Cover Letter procedures owned by Skills.

**Impact:** Its 30.3 KB system prompt was sent for every scheduled phase, including tasks that did not need most of those instructions.

**Resolution:** PR #35 merged. The Agent is now about 2 KB / 38 lines and retains intent routing, phase boundaries, config entry points, and global constraints.

### CTX-02 — Apply Skill loads every Apply detail at once

**Evidence:** Before PR #36, the 73.6 KB Skill loaded all application channels, field mapping, verification, recovery, ATS playbooks, trace audit, help queue, and reporting together.

**Impact:** One-click-only and read-only runs still loaded procedures for external ATS screens, field filling, account creation, and trace recovery.

**Resolution:** PR #36 is open as a focused Draft PR. It reduces the always-loaded Skill to about 18.6 KB / 110 lines and moves the remaining procedures into ten on-demand References: routing, account/login, one-click, verification, recovery, apply-control discovery, ATS playbooks, field mapping, cover-letter handling, and recording.

### CTX-03 — Scheduled prompts repeat Agent and Skill rules

**Evidence:** Before PR #35, daily-run.sh injected repeated one-tab/sequential and trust-signal rules into every phase prompt. Continuation prompts repeated Apply rules.

**Impact:** Every scheduled phase received duplicate instructions before its Skill was loaded.

**Resolution:** PR #35 merged. Runner prompts now focus on platform, phase, run paths, and expected outcomes; procedural rules stay in the owning Skills.

### CTX-04 — Discovery rules are repeated across Agent and Skill

**Evidence:** Schedule selection, query handling, previous-run dedupe, language priority, one-tab behavior, application handoff, and report/publish behavior appear in both the Agent and job-discovery/SKILL.md; some are also repeated in stage References.

**Impact:** Discovery policy is maintained in multiple places and can contradict itself.

**Required change:** The Agent routes. The Discovery Skill owns Discovery workflow. Each Reference owns only the detail for its stage or platform. Keep each rule in one authoritative location.

### CTX-05 — Cover Letter Skill is not a concise index

**Evidence:** cover-letter/SKILL.md repeats immutable P2, P1 structure, P3 research limits, language, and transition rules that also appear in its References and renderer/checker.

**Impact:** The same letter constraints are loaded more than once and are harder to maintain.

**Required change:** Keep the Skill as a short stage router. Put writing guidance in the relevant Reference and exact fixed wording/validation in the renderer and checker. Remove duplicate prose without weakening constraints.

### CTX-06 — Apply policy checker requires duplicated text

**Evidence:** Before PR #35, check-apply-policy.sh required some Apply statements in both the Agent and Apply Skill.

**Impact:** The checker prevented the Agent from becoming a concise router.

**Resolution:** PR #35 removed the Agent-copy requirement. PR #36 updates the checker to validate verification and account/login policies in their authoritative References while retaining the core Apply safety checks.

## Target ownership

| Concern | Single authoritative location |
|---|---|
| User intent and Skill routing | Primary Agent |
| Cross-workflow safety constraints | Primary Agent, only when truly global |
| Discovery workflow | job-discovery/SKILL.md |
| Discovery stage/platform/report detail | Corresponding Discovery Reference |
| Apply orchestration and gates | job-apply/SKILL.md |
| Apply channel routing | job-apply/references/application-routing.md |
| Account creation/login | job-apply/references/account-and-login.md, loaded only when encountered |
| One-click, verification, recovery, and ATS details | Corresponding Apply Reference, loaded conditionally |
| Candidate field mapping | job-apply/references/field-mapping.md, loaded only when filling |
| Vacancy-specific cover-letter application | job-apply/references/cover-letter-application.md, loaded only when needed |
| Application records and reporting | job-apply/references/recording.md, loaded when recording outcomes |
| Cover Letter workflow | cover-letter/SKILL.md |
| P1/P2/P3 writing detail | Corresponding Cover Letter Reference |
| Exact fixed letter wording and deterministic validation | Renderer/checker |
| Runtime values and phase selection | daily-run.sh arguments/environment only |

## Implementation order

1. Slim the Primary Agent and remove duplicate workflow instructions.
2. Remove repeated rules from scheduled phase/continuation prompts.
3. Modularize the Apply Skill into conditional References; update the policy checker to validate the authoritative location.
4. Remove duplicate rules from Discovery and Cover Letter entrypoints while preserving their existing on-demand References.
5. Review every changed instruction against its single source of truth and compare behavior before/after.

Use separate, focused PRs for independently reviewable changes. Each PR must state what was removed, what remains authoritative, and why behavior is unchanged.

## Non-goals

- No change to job matching, platform schedules, application ordering, form answers, submission policy, retry behavior, report format, or privacy boundaries.
- No concurrency/locking redesign.
- No new skills, plugins, services, configuration layers, or test framework.
- No runtime behavior changes disguised as documentation cleanup.
- No claim of local macOS/browser/OpenCode runtime validation unless it was actually run.

## Review checklist

- [ ] Each rule has one authoritative owner.
- [ ] The Primary Agent contains routing, not copied procedures.
- [ ] Only the active Skill and required References are loaded for a phase.
- [ ] Apply channel-specific instructions are not loaded when that channel is not used.
- [ ] Scheduled prompts contain run-specific inputs, not duplicated policy.
- [ ] Scripts validate the authoritative rule location without requiring duplicate copies.
- [ ] No Discovery, Apply, Cover Letter, reporting, or safety behavior changed.
- [ ] Documentation matches current OpenCode Agent/Skill loading behavior.
