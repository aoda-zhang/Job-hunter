# Job Hunter — OpenCode Context Audit

## Goal

Reduce repeated instructions and unnecessary context loaded during Job Hunter workflows.

Scope: OpenCode Agents, Skills, their References, and prompts injected by the scheduled runner. Prefer deleting, consolidating and simplifying. Preserve current Discovery, Apply, Cover Letter, reporting, safety and user-config behavior.

No feature work, runtime redesign, new tests, new services, or unrelated defect fixes.

## OpenCode loading model

Verified against the official OpenCode documentation:

- The selected Agent's Markdown body becomes its system prompt.
- OpenCode advertises permitted Skills by ID, name and description.
- A Skill's full body enters the conversation only when the Agent loads that Skill.
- Supporting Reference files are not loaded automatically; they enter context only when explicitly read.

Sources:
- https://opencode.ai/docs/agents
- https://opencode.ai/docs/skills
- https://opencode.ai/docs/instructions

## Current main baseline

Measured on `main` on 2026-12-12:

| File | Size | Loading behavior | Current ownership |
|---|---:|---|---|
| `.opencode/agents/job-hunter.md` | 2.0 KB / 38 lines | Agent system prompt for every Job Hunter session | User intent, Skill routing, phase boundaries, config entry points and global constraints |
| `.opencode/skills/job-discovery/SKILL.md` | 6.5 KB / 69 lines | Loaded for Discovery | Config/schedule resolution, stage order, global Discovery rules and output routing |
| `.opencode/skills/job-apply/SKILL.md` | 18.8 KB / 110 lines | Loaded for Apply | Apply orchestration and gates; ten conditional References own detailed procedures |
| `.opencode/skills/cover-letter/SKILL.md` | 2.1 KB / 39 lines | Loaded for letter generation/revision | Workflow routing; detailed writing rules are in five References |
| `.opencode/skills/company-research/SKILL.md` | 3.2 KB / 59 lines | Loaded only for company/interview research | Separate task-specific workflow |
| `.opencode/skills/report-cleanup/SKILL.md` | 3.5 KB / 85 lines | Loaded only for report cleanup | Separate task-specific workflow |
| `.opencode/scripts/daily-run.sh` | 17.5 KB / 446 lines | Scheduled runner | Starts Discovery and Apply in separate OpenCode sessions; supplies runtime inputs |
| `.opencode/scripts/check-apply-policy.sh` | 3.0 KB / 87 lines | Deterministic policy check | Validates the Apply Skill and authoritative policy References |

### Discovery References

- `step-1-collect.md` — 4.8 KB
- `step-2-merge-filter.md` — 5.2 KB
- `step-3-jd-review.md` — 14.7 KB before PR #40
- `linkedin.md` — 8.2 KB
- `indeed.md` — 11.1 KB
- `daily-report-format.md` — 27.0 KB before PR #40
- `job-index-and-audit.md` — 8.4 KB; owns previous-run/applied skip sets, dedupe and application-log/run-audit schemas

### Apply References

Apply currently uses ten on-demand References:

- `application-routing.md`
- `account-and-login.md`
- `one-click.md`
- `verification.md`
- `recovery.md`
- `apply-control-discovery.md`
- `ats-playbook.md`
- `field-mapping.md`
- `cover-letter-application.md`
- `recording.md`

The Apply Skill instructs the Agent when to read each. In particular, account handling is not loaded for external ATS forms when `applications.externalApply=false`; those forms remain read-only.

## Confirmed changes

### CTX-01 — Primary Agent duplicated workflow procedures

**Before:** The Agent was 30.3 KB / 124 lines and repeated Discovery, Apply, form, reporting and Cover Letter procedures.

**Resolution — PR #35 merged:** The Agent is now 2.0 KB / 38 lines. It routes intent and preserves phase/config/global constraints; workflow procedures stay in their owning Skills.

### CTX-02 — Apply Skill loaded every application procedure together

**Before:** The Apply Skill was 73.6 KB / 434 lines. One-click-only and read-only runs also loaded external ATS, field-mapping, account, retry, trace-audit and reporting details.

**Resolution — PR #36 merged:** The always-loaded Skill is now 18.8 KB / 110 lines. Channel- and condition-specific procedures are in ten References. The policy checker validates account and verification rules in their authoritative files instead of requiring copies in the Agent/Skill.

### CTX-03 — Scheduled prompts repeated Agent and Skill rules

**Before:** `daily-run.sh` injected duplicated sequential-browser and trust-signal rules into phase prompts and repeated Apply procedures in continuation prompts.

**Resolution — PR #35 merged:** The runner supplies platform, phase, run paths and expected outcomes. Discovery and Apply remain separate sessions. No concurrency or locking redesign was introduced.

### CTX-04 — Discovery dedupe and report ownership

**Current design:** `job-index-and-audit.md` is the single owner of previous-run/applied skip sets, dedupe rules and application-log/run-audit schemas. Step 1 and Step 2 reference it. The Discovery Skill owns schedule/config routing; stage References own their steps; `daily-report-format.md` owns report presentation. Do not move dedupe rules into a second location.

### CTX-06 — Report format duplicated and contradicted audit dedupe

**Evidence:** Before PR #40, `daily-report-format.md` defined a second report-level dedupe key and said excluded URLs must not be used cross-day. `job-index-and-audit.md` §1 is the authoritative dedupe source and explicitly includes excluded rows in the previous-run set.

**Impact:** The report formatter could make a different skip decision from Discovery and could reopen excluded rows inconsistently.

**Proposed resolution — PR #40:** Remove report-level dedupe decisions and point to `job-index-and-audit.md` §1 for within-run, cross-source and cross-day dedupe.

### CTX-05 — Cover Letter rules repeated across Discovery and writing References

**Remaining issue — PR #40 open (Draft):**

- Discovery Step 3 repeats full-JD capture, language, P1/P2/P3, rendering, validation and upload details already owned by the Cover Letter and Apply Skills.
- `jd-analysis.md` repeats P3 source restrictions and P2 immutability owned by `p3-guidance.md` and `structure.md`.
- `fields.md` repeats P3 content/length, paragraph structure and German formatting owned by other References.
- `structure.md` repeats P3 word budgets owned by `p3-guidance.md`.
- `daily-report-format.md` repeats employer-facing language rules owned by Apply/Cover Letter.
- The Submitted-table example in `daily-report-format.md` has an unclosed Markdown fence.

**Proposed resolution — PR #40:** Discovery Step 3 keeps only generation triggers, the `message.md` artifact, field evidence and report timing. Cover Letter References each retain their own rule domain. The report Reference keeps report language and structure only; the example fence is fixed.

## PR #40 behavior-preservation review

Static review found one scope issue that must be resolved before PR #40 is merged:

- Its Step 3 rewrite changes the Discovery generation trigger from `common.isNeededCover=true` to also generate a letter whenever an inspected form exposes a cover-letter field, even when the setting is false.
- The existing Apply workflow already owns this field-triggered case: `job-apply/SKILL.md` §4 and `references/cover-letter-application.md` generate the vacancy-specific letter when a form exposes a field and no letter exists.
- Therefore the new Step 3 condition moves this generation earlier, from Apply into Discovery. It is not required to remove duplicated instructions and changes phase ownership/timing.

**Required for a behavior-preserving context refactor:** keep Discovery generation controlled by `common.isNeededCover`; retain full JD capture when either the setting is enabled or `coverLetterField=true`, so Apply has the source it needs; let the existing Apply Reference generate a field-triggered letter during Apply. If earlier generation is an intentional product change, separate it from PR #40 and review it as a distinct behavior change.

No runtime checks were run for this documentation/context audit. PR #40 is Draft and currently has no submitted reviews or check runs visible.

## PR #35 behavior-preservation review

One pre-existing manual-run safeguard was removed from the Primary Agent but is not present in the replacement Skill or any current `.opencode/scripts/` file:

- **Manual Discovery lock check:** the old Agent required a manually started Discovery run to check `reports/runs/.daily-run.lock` before its first browser action and stop when a scheduled run owned the lock.
- The current scheduled `daily-run.sh` still creates and checks that lock, but manual OpenCode runs do not execute that wrapper. The current Primary Agent and Discovery Skill contain no equivalent check.
- This leaves a gap where a manually started Discovery session can drive the same browser while the scheduled runner is active.

**Required:** restore the manual-run lock check in the Discovery workflow (preferably a small reusable check in the existing runner/helper, not another broad policy block). Preserve the scheduled lock behavior. This is a behavior-preservation fix, not an invitation to redesign concurrency or add a new lock system.

Other sampled PR #35 removals were found in their owning Skills/References: apply queue and per-job failure policy, form scanning/filling, post-fill verification, field mapping, reporting, and the existing desktop-copy workflow. The removed apply-policy string checks were replaced by checks against the current authoritative Apply Skill/References.

## Merged context PR review

Static source comparison of the merged context refactors:

- **PR #35 — Primary Agent / runner:** the large workflow blocks were moved into the owning Skills and scheduled prompts now pass phase-specific inputs. The manual Discovery lock check is the identified behavior gap above.
- **PR #36 — Apply:** the removed per-job, one-click, form-discovery, field-mapping, verification, recovery and recording sections now have corresponding on-demand References. The recording Reference points to `job-index-and-audit.md` for the shared application-log schema instead of copying its table.
- **PR #37 — Discovery:** the Skill now routes through stage and platform References; the stage order, one-tab behavior, trust-signal gate, filters and reporting flow remain represented in the current Skill/References. The later PR #39 attempt to move dedupe ownership was not merged, so current main retains `job-index-and-audit.md` as the canonical dedupe owner.
- **PR #38 — Cover Letter:** the workflow index now loads JD analysis, P3 guidance, fields, structure and review at the relevant steps. The sampled fixed-paragraph, language, salutation, city, approved-letter, full-stack alignment, PDF freshness and P3 rules remain represented in References or the existing checkers.

This is a static source review, not a claim of local OpenCode/browser execution. No new tests were added or run for this audit.

## Remaining cross-file duplication

The PR #40 branch still leaves a few instructions in multiple active context sources:

1. **Message artifact creation:** Discovery Step 3 says to create a 3–5 sentence `message.md`; Apply's `cover-letter-application.md` repeats the same creation rule as a fallback. Assign message creation to the Cover Letter workflow and let Apply consume the artifact (or invoke that workflow if it is missing).
2. **Full JD capture:** Cover Letter's `jd-analysis.md` owns complete JD capture and `jd.txt`. Apply's `cover-letter-application.md` repeats the expansion/copy procedure when the file is missing. Keep the recovery path, but route it through the Cover Letter Skill rather than maintaining a second capture procedure.
3. **Apply cover-letter routing:** `job-apply/SKILL.md` already decides when to load `cover-letter-application.md`; that Reference repeats the same load condition in its introduction. The Skill should own routing, while the Reference owns the procedure.
4. **Phase boundaries:** The Primary Agent states the `JOB_HUNTER_PHASE` boundaries, and Discovery repeats the same split-phase prohibitions. Keep the global gate in the always-loaded Agent; the Skill should describe only its stage handoff and link back to that gate.
5. **Cover Letter Skill summary:** `cover-letter/SKILL.md` repeats complete JD capture/ranking/language, P3 source limits, P2 immutability and review/check instructions already defined by `jd-analysis.md`, `p3-guidance.md`, `structure.md` and `review.md`. Keep the Skill as a short ordered router (read the relevant Reference, render, review); keep detailed rules in their References.

These are context-only consolidation candidates. Preserve the missing-artifact recovery, phase isolation and existing application outcomes; do not remove safeguards merely to reduce line count.

## Trust-signal rule duplication

The same trust-signal policy is loaded more than once within each active phase:

- **Discovery:** the Primary Discovery Skill defines primary-platform stop-all and third-party per-vacancy handling. The LinkedIn and Indeed References restate both actions, and Step 1 repeats the CAPTCHA/login/rate-limit stop rule.
- **Apply:** the Apply Skill states third-party per-job handling in both its queue rules and detailed hard rules; primary-platform halt behavior is also repeated in the hard-rule section.

Keep one shared rule owner per phase. Platform References should retain only platform-specific signal recognition and point to the Discovery Skill for the response; Step 1 should point to the same rule. In Apply, keep the always-loaded hard gate and make the shorter queue rule a pointer, or vice versa. Preserve the separate Discovery and Apply gates because they run in separate sessions.

### Additional Apply Skill self-duplication

The always-loaded `job-apply/SKILL.md` repeats two operational rules internally:

- One-vacancy-at-a-time appears in the queue overview, the global application rule and `§1a`. Keep the global rule once; `§1a` should add only the record-before-next requirement.
- The CAPTCHA prohibition appears in the global hard rules and again in the detailed third-party signal rule (and in the conditional recovery Reference). Keep the prohibition once in the always-loaded hard rules; the detailed rule should cover classification and retry routing only.

These are safe wording consolidations; preserve the per-vacancy sequence and the no-bypass safety gate.

## PR #40 JD-expansion rule check

One instruction removed from Discovery Step 3 is not explicit in the new Cover Letter owner:

- The old Step 3 required clicking `… more`, `Show more` or `Mehr anzeigen` before saving the complete posting.
- The PR #40 `jd-analysis.md` says to read and save the complete JD, but does not state how to expand a collapsed description.
- Discovery's technical-stack check already expands the JD, and Apply's missing-`jd.txt` recovery also says to expand it. However, a standalone Cover Letter Skill invocation does not have that explicit instruction.

**Required:** put the expand-before-capture rule in `cover-letter/references/jd-analysis.md`, its canonical owner. This preserves the old behavior across Discovery, Apply recovery and standalone cover-letter requests without keeping a duplicate in Step 3.

## Default-agent configuration dependency

The local config sets `default_agent: "orchestrator"`, but the repository's `.opencode/agents/` directory currently defines only `job-hunter.md` (`mode: primary`). No local `orchestrator` definition is present.

OpenCode's current Agent documentation says the configured default must exist, be visible and support primary use; otherwise it falls back to `build`, then the first visible primary-capable Agent. Therefore:

- If the user's global config supplies a visible primary `orchestrator`, this project setting may be intentional.
- If it does not, a manual session may fall back to `build` instead of selecting the repository's `job-hunter` routing Agent.
- The scheduled runner explicitly passes `--agent job-hunter`, so this uncertainty concerns manual sessions.

**Status: environment-dependent, not yet confirmed as a defect.** Verify the actual merged OpenCode configuration before changing the default or adding another Agent. Do not duplicate the global orchestrator inside this repository without evidence.

## Target ownership

| Concern | Single authoritative location |
|---|---|
| User intent and Skill routing | Primary Agent |
| Cross-workflow safety constraints | Primary Agent, only when truly global |
| Discovery config/schedule and stage routing | `job-discovery/SKILL.md` |
| Discovery dedupe and application-log/run-audit state | `job-discovery/references/job-index-and-audit.md` |
| Collection mechanics | `job-discovery/references/step-1-collect.md` |
| Merge, cross-source and shallow filtering | `job-discovery/references/step-2-merge-filter.md` |
| Full JD checks and cover-letter trigger | `job-discovery/references/step-3-jd-review.md` |
| Report structure, language and ordering | `job-discovery/references/daily-report-format.md` |
| Apply orchestration and gates | `job-apply/SKILL.md` |
| Apply channel, account, form, verification, recovery and record details | Corresponding Apply Reference, loaded conditionally |
| Cover Letter workflow routing | `cover-letter/SKILL.md` |
| JD capture and P1 responsibility classification | `cover-letter/references/jd-analysis.md` |
| Company research and P3 | `cover-letter/references/p3-guidance.md` |
| JSON schema and personal/local data | `cover-letter/references/fields.md` |
| Four-paragraph structure and fixed wording | `cover-letter/references/structure.md` and renderer |
| Automated and manual review | `cover-letter/references/review.md` and checkers |
| Runtime values and phase selection | `daily-run.sh` arguments/environment |

## PR status

- **PR #35 — merged:** Primary Agent and scheduled prompt context reduction.
- **PR #36 — merged:** Apply Skill modularization and conditional References.
- **PR #39 — closed, not merged:** Its branch became stale after main advanced; it was superseded rather than merged.
- **PR #40 — open, Draft:** Remove remaining Cover Letter/Discovery duplication and fix report-format fence.

## Remaining review

1. Review PR #40 and merge only after static review is clean.
2. Recheck remaining Skills and scripts for repeated instructions injected into active sessions.
3. Re-measure the actual Agent + active Skill + required References for Discovery, one-click Apply, external Apply and Cover Letter workflows.
4. Update this audit with final context sizes and any remaining duplication.

## Non-goals

- No change to job matching, platform schedules, application ordering, form answers, submission policy, retry behavior, report semantics or privacy boundaries.
- No concurrency/locking redesign.
- No new Skills, plugins, services, configuration layers or test framework.
- No runtime behavior changes disguised as documentation cleanup.
- No claim of local macOS/browser/OpenCode runtime validation unless it was actually run.

## Review checklist

- [ ] Each rule has one authoritative owner.
- [ ] The Primary Agent contains routing, not copied procedures.
- [ ] Only the active Skill and required References are loaded for a phase.
- [ ] Apply channel-specific instructions are not loaded when that channel is not used.
- [ ] Scheduled prompts contain run-specific inputs, not duplicated policy.
- [ ] Scripts validate authoritative rule locations without requiring duplicate copies.
- [ ] Discovery, Apply, Cover Letter, reporting, privacy and safety behavior remain unchanged.
- [ ] Documentation matches current OpenCode Agent/Skill loading behavior.
