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
| .opencode/agents/job-hunter.md | 30.3 KB / 124 lines | Agent system prompt whenever job-hunter is selected | Contains detailed Discovery, Apply, form, report, and Cover Letter procedures that belong in Skills. |
| .opencode/skills/job-discovery/SKILL.md | 16.4 KB / 97 lines | Loaded on Discovery tasks | Already points to stage References, but repeats rules from the Agent and some stage documents. |
| .opencode/skills/job-apply/SKILL.md | 73.6 KB / 434 lines | Entire body loaded when Apply starts | Monolithic: Easy Apply, external forms, field mapping, verification, retries, ATS playbooks, trace audit, and reporting all load together. |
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
- The runner appends long SERIAL_RULE and STOP_RULE text to all four platform/phase prompts. These rules are also present in the Agent and Skills.
- The runner's continuation prompt repeats Apply rules already defined in job-apply.
- check-apply-policy.sh explicitly requires some Apply rules to appear in both the Agent and job-apply/SKILL.md, enforcing duplication.
- opencode.json has no instructions array. No root AGENTS.md was found. The scheduled runner explicitly selects job-hunter.

## Confirmed findings

### CTX-01 — Primary Agent duplicates workflow instructions

**Evidence:** The Agent contains detailed Discovery query/filter/dedupe/report rules, Apply queues and form handling, phone mapping, verification, help queue, publishing, and Cover Letter routing details. The same behavior is documented in the owning Skills.

**Impact:** The Agent's 30.3 KB system prompt is sent for every scheduled phase, including tasks that do not need most of those instructions. Copies can drift.

**Required change:** Keep only Agent identity, intent-to-Skill routing, phase boundaries, config entry points, and truly global safety rules. Move workflow details to their owning Skill or Reference, then delete duplicate copies.

### CTX-02 — Apply Skill loads every Apply detail at once

**Evidence:** The 73.6 KB Skill contains all application channels, form scanning/filling, field mapping, verification, bot-check recovery, ATS playbooks, trace audit, help queue, and report recording. It has no stage-specific References.

**Impact:** Even a run using only one-click applications loads external ATS procedures and the full field-mapping table. A run with externalApply=false still loads detailed external-form execution instructions.

**Required change:** Keep job-apply/SKILL.md as a concise controller. Move channel-specific and conditional procedures into References and read each only when needed. Do not split into additional Skills unless a genuinely independent workflow requires separate routing.

### CTX-03 — Scheduled prompts repeat Agent and Skill rules

**Evidence:** daily-run.sh injects repeated one-tab/sequential and trust-signal rules into every phase prompt. Discovery and Apply prompts also restate workflow behavior already defined in their Skills. Continuation prompts repeat Apply rules.

**Impact:** Every scheduled phase receives duplicated instructions before its Skill is loaded.

**Required change:** Keep prompts limited to runtime inputs: platform, phase, report/run paths, and the requested outcome. Keep procedural rules in one authoritative Agent/Skill location.

### CTX-04 — Discovery rules are repeated across Agent and Skill

**Evidence:** Schedule selection, query handling, previous-run dedupe, language priority, one-tab behavior, application handoff, and report/publish behavior appear in both the Agent and job-discovery/SKILL.md; some are also repeated in stage References.

**Impact:** Discovery policy is maintained in multiple places and can contradict itself.

**Required change:** The Agent routes. The Discovery Skill owns Discovery workflow. Each Reference owns only the detail for its stage or platform. Keep each rule in one authoritative location.

### CTX-05 — Cover Letter Skill is not a concise index

**Evidence:** cover-letter/SKILL.md repeats immutable P2, P1 structure, P3 research limits, language, and transition rules that also appear in its References and renderer/checker.

**Impact:** The same letter constraints are loaded more than once and are harder to maintain.

**Required change:** Keep the Skill as a short stage router. Put writing guidance in the relevant Reference and exact fixed wording/validation in the renderer and checker. Remove duplicate prose without weakening constraints.

### CTX-06 — Apply policy checker requires duplicated text

**Evidence:** check-apply-policy.sh checks for required Apply statements in both job-hunter.md and job-apply/SKILL.md.

**Impact:** The checker prevents the Agent from becoming a concise router because it requires workflow rules to be copied there.

**Required change:** Check the authoritative Apply location only. Keep the checker aligned with the final Reference layout; do not weaken the actual policy checks.

## Target ownership

| Concern | Single authoritative location |
|---|---|
| User intent and Skill routing | Primary Agent |
| Cross-workflow safety constraints | Primary Agent, only when truly global |
| Discovery workflow | job-discovery/SKILL.md |
| Discovery stage/platform/report detail | Corresponding Discovery Reference |
| Apply orchestration and gates | job-apply/SKILL.md |
| Apply channel, field, verification, recovery, and recording detail | Corresponding Apply Reference, loaded conditionally |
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
