# Job Hunter Refactor Audit & Change Plan

> Status: proposed baseline for review. This document records findings confirmed during the initial P0 inspection and separates them from items that still require repository-wide verification.
>
> Rule: implementation PRs must follow this document. A finding is not considered fixed merely because code was moved; behavior and invariants must be verified against the baseline.

## 1. Purpose and operating model

The goal is to reduce duplicated instructions and unnecessary model context while preserving Job Hunter's existing product behavior. Refactoring must not silently change job discovery, matching, application eligibility, application submission, audit records, reporting, or user preferences.

Use this sequence:

1. Audit the current main branch and record findings here.
2. Agree on the finding, intended change, scope, non-goals, and acceptance criteria before implementation.
3. Create one focused PR per independently reviewable change.
4. Review every PR against this document and the pre-change implementation.
5. Run the relevant automated checks and targeted regression scenarios.
6. Update this document with the PR link, test evidence, review outcome, and any accepted deviation.

Do not combine unrelated cleanup with behavior changes. Do not merge a refactor PR while its acceptance checks are unverified.

### 1.1 Local single-user scope

Job Hunter is a local tool used by one person to discover, analyze and apply for jobs. Audit and implementation priorities are limited to reliable local execution:

- Find and filter relevant vacancies without silently missing or misclassifying them.
- Prepare the correct vacancy-specific materials and submit only accurate, verified application data.
- Record the real outcome and preserve enough local evidence to diagnose failures.
- Keep LinkedIn and Indeed failure handling independent, as explicitly required by the user.

Do not add product-scale architecture, multi-user support, databases, distributed coordination, generalized plugin systems or infrastructure solely for hypothetical future use. Do not redesign sequential workflows for concurrency the user does not run. Treat disabled or unused workflows as low priority unless they can affect the normal job-search / Apply path. Keep one PR per root-cause fix: do not split a completing follow-up into a second stacked PR. Add only focused tests for uncovered behavior; do not duplicate existing coverage. A cleanup is worth doing only when it reduces actual failure risk, removes a real contradiction, or materially simplifies the local workflow without changing its behavior.

When prioritizing findings, distinguish **runtime correctness / data safety** from **documentation-only**, **disabled-path**, **rare conditional** and **style-only** issues. The first group comes first; the others should not block a reliable local Discovery and Apply flow.

## 2. Principles and non-negotiable invariants

### 2.1 Behavior preservation

Unless a finding explicitly authorizes a behavior change, preserve:

- Discovery source selection, schedules, query/filter semantics, collection and deduplication.
- JD matching criteria and the set of matched jobs.
- Language classification and the intended application priority.
- Third-party / agency job eligibility.
- applications.externalApply behavior: enabled means the configured external application workflow may submit; disabled means read-only inspection.
- Account creation behavior as defined by the current application policy and user config.
- Easy Apply and external ATS workflows.
- CAPTCHA, access-control and platform-wide stop rules.
- Form scanning, candidate field mapping, mandatory verification and submit gating.
- Application attempt records, help.json, audit traces, coverage gate, and report structure.
- Existing user config compatibility, except for explicitly approved schema migrations.

### 2.2 Context and instruction loading

- The Primary Agent should contain routing, orchestration and truly global constraints—not copies of every Skill's procedure.
- A Skill should be a concise entrypoint and workflow controller.
- References should be loaded only when the corresponding workflow stage needs them.
- Deterministic scripts should own deterministic operations where scripts already exist.
- Moving text into references is not a token optimization if the main workflow still loads every reference. Verify the actual loading path.

### 2.3 Evidence discipline

Each finding must be labelled:
- Confirmed: directly observed in current code/config or reproduced by a test.
- Potential: plausible risk requiring further inspection or reproduction.
- Historical: previously observed but must be rechecked against current main.

Never describe a potential issue as a confirmed bug. Never claim runtime validation when only static inspection was performed.

## 2.4 Writing standard — concise by default

All Agent, Skill, Reference, config-description and project-documentation text must be simple, direct and non-repetitive.

- State each rule once, in its authoritative location.
- Prefer short imperative sentences and concrete conditions.
- Remove introductions, repeated explanations, generic reminders and examples that add no new behavior.
- Keep only information needed to make a decision or execute a step.
- Preserve exact constraints, exceptions, safety gates, failure handling and acceptance criteria; brevity must not weaken behavior.
- Load detailed instructions only at the workflow stage that needs them.

For audit findings, use: **problem → evidence → impact → required change → test**. Keep evidence to the minimum needed to reproduce the issue. Do not repeat the same fact across sections.

Review every instruction change for behavioral completeness and unnecessary wording. Smaller files or fewer tokens alone do not prove better instructions.

## 3. Confirmed findings from the initial P0 inspection

### JH-001 — Primary Agent contains duplicated workflow-specific instructions

- Status: Confirmed (initial inspection; revalidate exact current size before implementation).
- Evidence: .opencode/agents/job-hunter.md contained substantial Discovery, Apply, form-handling, reporting and platform-specific instructions that overlap with dedicated Skills and References.
- Risk: Every routed task can carry unrelated instructions; duplicated rules can drift.
- Direction: Keep only intent routing, config loading policy, orchestration, global safety constraints and execution-mode boundaries in the Primary Agent. Delegate detailed Discovery, Apply and Cover Letter behavior to their owning Skills.
- Non-goals: Do not change Discovery filters, application eligibility, form behavior, or cover-letter wording.
- Acceptance: Agent routes every supported task to the correct Skill; no required global rule is lost; references to moved sections are updated; no conflicting copies remain.

### JH-002 — job-apply/SKILL.md is oversized and mixes multiple responsibilities

- Status: Confirmed (initial inspection; revalidate against current main).
- Evidence: .opencode/skills/job-apply/SKILL.md was approximately 73.7 KB and mixed policy, channel-specific workflows, ATS playbooks, form handling, field mapping, records, retries and audit instructions.
- Risk: Large context payload and poor separation between workflow control and detailed execution guidance.
- Direction: Make SKILL.md a short workflow entrypoint. Move detailed material into focused references, loaded conditionally:
  - application-policy.md
  - easy-apply.md
  - external-ats.md
  - form-handling.md
  - field-mapping.md
  - application-records.md
  - retry-and-audit.md
- Non-goals: Do not rewrite procedures merely for style. Preserve all safety checks, edge cases, field mappings, record schemas and report requirements.
- Acceptance: Every original rule has a traceable destination; the correct reference is loaded at the correct stage; no required section is dropped; cross-references resolve; normal one-click flow does not load unrelated ATS/form/retry details.

### JH-003 — Scheduled continuation behavior conflicts with unlimited-run wording

- Status: Confirmed (initial inspection).
- Evidence: daily-run.sh sets JOB_HUNTER_MAX_CONTINUATIONS with a default of 1, while parts of the Agent / Apply instructions described the run as having no session/step limit or implied that the coverage gate could be retried without bound.
- Risk: Scheduled runs may stop with unmatched rows while the model instructions claim that it must continue indefinitely; incomplete work may be misreported.
- Direction: Distinguish manual execution from scheduled execution. Manual runs follow the interactive workflow and explicit stop conditions. Scheduled runs obey the wrapper's continuation cap; if coverage remains incomplete, report the exact remaining rows and mark the run incomplete.
- Non-goals: Do not increase the scheduler continuation cap or change scheduling cadence as part of this documentation/policy alignment.
- Acceptance: Agent, Skill, scheduler prompts and scripts describe the same execution limit; an incomplete scheduled run cannot be reported as complete.

### JH-004 — Language-priority scope must match the scheduler's per-source cycle

- Status: Confirmed scope clarification from the user's requirement and scheduler structure.
- Evidence: The requested behavior is English before German after each Discovery. The scheduled wrapper runs source-specific Discovery / Apply cycles separately. A global cross-source queue would change the intended execution model.
- Risk: Instructions that require a global queue can conflict with source-by-source scheduling or defer one source's applications until a later source finishes Discovery.
- Direction: Apply English → German → Other/Unknown within each Discovery run, preserving report order within each language group. Do not create a cross-source global queue unless the user explicitly changes the requirement.
- Non-goals: Do not alter language detection, matching eligibility, source schedule or report order.
- Acceptance: Tests/fixtures prove English rows precede German rows within one Discovery run; Other/Unknown rows remain included; scheduled source cycles remain independent.

### JH-005 — Apply policy checker is coupled to old document locations and literal wording

- Status: Confirmed (initial inspection).
- Evidence: .opencode/scripts/check-apply-policy.sh searched for required policy phrases in specific Agent / Skill files. Moving authoritative rules without updating the checker would make the checker fail or validate stale copies.
- Risk: False failures after refactoring, or false confidence because the checker validates duplicated/non-authoritative text.
- Direction: Validate policy in the authoritative policy reference and mandatory form-verification rule in the form-handling reference. Keep assertions stable and meaningful; avoid brittle wording-only checks where a structural or behavior test is practical.
- Non-goals: Do not weaken or remove existing safety gates.
- Acceptance: Checker passes with the new source-of-truth locations; deliberately removing a required rule causes a clear failure.

### JH-006 — Withdrawn as duplicate

- Status: Withdrawn during the 2026-12-12 duplicate review; consolidated into JH-010.
- Reason: The obsolete `applications.requireNoAccount` example key is already included in JH-010's account-creation policy mismatch. JH-010 additionally captures the missing `accountCreation` block on current main, the proposed enabled block with blank credentials, and the broken empty-block fallback behavior. These belong to one account-creation configuration contract and should be fixed and tested together.
- Canonical finding: JH-010. Keep this withdrawn entry only as audit history.

### JH-007 — Apply report-back requirements must survive extraction

- Status: Confirmed preservation requirement.
- Evidence: The original Apply Skill's report-back section included precise distinctions between attempted, submitted, blocked, failed, skipped and not-started rows, plus attempt-record and unattempted-count semantics.
- Risk: A simplified replacement can lose audit precision and overstate completion.
- Direction: Preserve the full reporting contract in the Apply workflow or its application-records reference.
- Non-goals: Do not simplify status categories or redefine what counts as an attempt.
- Acceptance: The extracted workflow retains the exact status semantics, help.json question IDs, unattempted count and explicit incomplete-run reporting.

### JH-008 — Language-priority instructions still require a cross-source global queue

- Status: Confirmed on current main.
- Evidence:
  - `.opencode/agents/job-hunter.md` instructs Apply to process English, then German, then Other/Unknown "across every source" and to build one global queue across all sources.
  - `.opencode/skills/job-discovery/SKILL.md` says the Apply phase uses one global language-priority queue across all sources and posting types.
  - `.opencode/skills/job-apply/SKILL.md` also requires a global queue across all source sections in its current-main `§1` / `§1a` rules.
  - `.opencode/scripts/daily-run.sh` executes a complete LinkedIn discovery → LinkedIn apply cycle before starting the Indeed discovery → Indeed apply cycle. It does not discover all sources first and then apply globally.
  - The user-approved requirement is language ordering within each Discovery run, not a cross-source global queue.
  - PR #18 changes the Agent and extracted Apply policy to the correct per-Discovery scope, but does not change `job-discovery/SKILL.md`; therefore it does not fully resolve the contradiction.
- Risk: The instructions promise an ordering the scheduler cannot implement. They can also cause the agent to wait for jobs from a source whose Discovery has not started, or misrepresent the actual application order.
- Direction: Align the Agent and Discovery Skill with the existing source-scoped scheduler: after each source's Discovery, apply that source's matched jobs in English → German → Other/Unknown order, preserving report order within each language group. Do not introduce cross-source buffering or change scheduler phase order.
- Non-goals: Do not change JD language classification, matching eligibility, source schedules, source order, or the user's English-before-German preference within each Discovery run.
- Acceptance: Agent, Discovery Skill, Apply Skill / policy reference and scheduler prompts describe the same source-scoped lifecycle; the policy checker covers all authoritative files; tests or a deterministic fixture prove language ordering within one source; a two-source scenario proves LinkedIn Apply completes before Indeed Discovery/Apply begins and no cross-source queue is implied.

### JH-009 — JD-language classification text contradicts report ordering

- Status: Confirmed on current main.
- Evidence: `.opencode/skills/job-discovery/references/step-3-jd-review.md` says JD language "never excludes, defers, reorders or down-ranks" a job. The same Discovery Skill and `daily-report-format.md` require matched rows to be ordered English → German → Other → Unknown within each source section. `README.md` repeats the broad "never excludes, defers or reorders" wording, while `.opencode/agents/job-hunter.md` explicitly requires English applications first, then German, then other / unknown.
- Risk: The phrase can be read as prohibiting the explicitly required report/application ordering, causing inconsistent interpretation between JD classification and report generation.
- Direction: Clarify in the JD-review reference and README that JD language never changes match eligibility or classification; after classification, it is used as the approved English → German → Other / Unknown presentation and application-priority key.
- Non-goals: Do not change language detection, match results, report sort keys beyond the already approved language-first ordering, or source order.
- Acceptance: The JD-review rule, Discovery Skill, report format, primary agent and README consistently distinguish matching from post-classification ordering; a German JD remains eligible under the same matching checks as an English JD, while English applications are processed first.

### JH-010 — PR #18 enables account creation with empty example credentials

- Status: Confirmed as an account-creation configuration defect on current main and in the proposed PR #18 diff, with different failure modes.
- Evidence:
  - Current main's `.opencode/skills/job-apply/SKILL.md` directs account registration through `applications.accountCreation.enabled` and requires `.email` / `.password`, but current `job-hunter.config.example.json` has no `accountCreation` block and still has the obsolete `applications.requireNoAccount: true` key (the original JH-006 observation).
  - PR #18 changes the example to `applications.accountCreation` with `enabled: true`, `email: ""` and `password: ""`.
  - PR #18's extracted application policy falls back to `applicant.email` only when the entire `accountCreation` block is absent. The proposed example block is present but its email/password are empty, so the fallback does not apply.
- Risk: Current main's policy and example config disagree about whether account creation is allowed and where credentials come from. PR #18 removes that stale key but replaces it with an enabled block containing unusable blank credentials. The proposed policy checker checks for the presence of the accountCreation key/rule, not that enabled credentials are usable.
- Direction: Align the current-main policy and example config, then define and validate an explicit safe default and fallback contract. Do not ship an enabled account-creation block with blank credentials. If account creation is enabled, require a non-empty email (or a documented fallback) and password before any registration attempt. Keep credentials in the ignored personal config only.
- Non-goals: Do not expose credentials in tracked files, invent a password, or silently enable account creation for users who have not configured it.
- Acceptance: Example config and schema agree with the Apply policy; enabled account creation with missing credentials fails before browser interaction with a clear config error; disabled account creation never attempts registration; fallback behavior is explicit and tested; policy checker catches invalid enabled configuration and stale `requireNoAccount` usage.

### JH-011 — Discovery matching rules are repeated in the always-loaded Skill and stage references

- Status: Confirmed on current main.
- Evidence:
  - `.opencode/skills/job-discovery/SKILL.md` §1 includes the concrete technical-keyword match set, one-term threshold, supporting-only rule, retired stack keys, shallow-exclude behavior and early-strict-title behavior.
  - `references/step-2-merge-filter.md` repeats the retired stack keys, the no-stack-prefilter rule and much of the shallow / early-strict title-filter behavior.
  - `references/step-3-jd-review.md` repeats the concrete CV technology list, alias rules, one-term threshold, generic supporting-only terms and matching examples.
  - The Discovery Skill requires all three stage references in sequence for every run, so these repeated rules are loaded alongside the top-level copies rather than conditionally.
- Risk: Repeated policy text increases every Discovery run's context and creates multiple locations that can drift when matching rules change.
- Direction: Keep the top-level Skill focused on workflow orchestration and config-field inventory. Make the owning stage reference the single authoritative location for each detailed rule: title gates in step 2; full-JD matching and language classification in step 3. Keep only short pointers in the Skill and other stages.
- Non-goals: Do not change matching criteria, title normalization, keyword aliases, minMatches, shallow-filter behavior, earlyStrictMatch behavior, or the set of jobs reaching JD review.
- Acceptance: A rule-to-location inventory maps every current condition to one authoritative owner; duplicate copies are removed or reduced to pointers; a before/after fixture proves identical kept, review, matched and excluded job sets and identical ordering.

### JH-012 — PR #18 removes the manual-run scheduler-lock check without relocating it

- Status: Historical PR #18 concern; not a current-main defect. Current main still has the manual-run lock check in the Primary Agent.
- Evidence:
  - Current-main `.opencode/agents/job-hunter.md` says a manually started Discovery run must check `reports/runs/.daily-run.lock` before its first browser call and stop if the scheduled-run PID is alive.
  - PR #18 removes this instruction from the Primary Agent.
  - The current `job-discovery/SKILL.md` and PR #18's replacement Primary Agent do not contain the lock check.
  - `.opencode/scripts/daily-run.sh` creates and owns the lock for scheduled runs, so removing the manual-side check removes the documented protection against a manual run driving the browser during a scheduled run.
- Risk: A manual Discovery session can overlap with a scheduled run and drive the same browser, corrupting both sessions' results or state.
- Direction: Move the manual-run lock check into the Discovery workflow before its first browser action. Keep scheduled wrapper ownership unchanged. If a lock is present with a live PID, stop without opening or navigating a browser tab.
- Non-goals: Do not change the scheduler lock format, scheduled-run behavior, or introduce a new locking service.
- Acceptance: The manual Discovery entrypoint checks the lock before any browser tool call; a live-lock fixture proves it stops with no browser interaction; a stale-lock fixture follows the documented stale-lock behavior without deleting a live lock.

### JH-013 — Manual Apply completion rule conflicts with the trace-audit stop rule

- Status: Confirmed on current main and remains in the proposed PR #18 extraction.
- Evidence:
  - Current-main `.opencode/skills/job-apply/SKILL.md` §1 says a failed coverage gate is the next work queue: continue applying the remaining vacancies and re-run the gate until it passes; manual runs end only when all matched vacancies have outcomes, a primary-platform halt occurs, or the user stops.
  - The same Skill's §4g says that after the one trace-audit retry, if the coverage gate still fails, stop and report remaining rows as `not_started`.
  - PR #18 moves the same stop instruction into `references/retry-and-audit.md`, while `references/application-policy.md` still says manual runs continue until every vacancy has an outcome.
- Risk: A manual Apply run can receive contradictory instructions about whether it must continue processing unattempted matched jobs or stop after one audit retry. This can produce avoidable incomplete runs.
- Direction: Separate the trace-audit retry budget from the overall manual coverage loop. The audit may run once and may retry only its listed thin/fabricated outcomes; after that, manual Apply must continue with genuinely unattempted rows until the coverage gate passes or an explicit stop condition occurs. Scheduled runs remain bounded by the wrapper and must mark any remaining rows incomplete.
- Non-goals: Do not add repeated trace audits, repeat the same audit retry list, or increase the scheduled continuation cap.
- Acceptance: Manual and scheduled scenarios are tested separately: manual runs continue processing unattempted rows after the one audit retry until coverage passes; scheduled runs obey the configured continuation cap and report incomplete when it is exhausted.

### JH-014 — PR #14 P3 validator rejects part of its documented German A2 word budget

- Status: Historical PR #14-only finding; not present in current main and not an implementation candidate.
- Evidence:
  - PR #14's `p3-guidance.md` allows German P3 to contain 25–35 words when the A2 sentence is included in P4.
  - PR #14's `scripts/p3_validation.py` sets the maximum to 35 for this case but leaves the minimum at 30, so valid 25–29-word German P3 paragraphs are rejected.
- Risk: The validator and writing guidance disagree; a valid short German P3 can fail validation and trigger unnecessary regeneration or a blocked letter.
- Direction: When `jd_requires_fluent_german` is true and the letter language is German, validate the documented 25–35 range. Keep the normal German range at 30–45.
- Non-goals: Do not change the approved P3 word budgets or fixed P1/P2/P4 text.
- Acceptance: Add boundary tests for 24, 25, 29, 30, 35 and 36 words for German with A2; only 25–35 pass.

### JH-015 — PR #14 P3 validator does not enforce its exact three-sentence structure

- Status: Confirmed in the proposed PR #14 diff; not a current-main behavior.
- Evidence:
  - PR #14's P3 guidance and validator comments define exactly three sentences: one immutable Foundation and two dynamic sentences.
  - `scripts/p3_validation.py` only fails when the dynamic part has fewer than two terminal punctuation marks (`len(terminals) < 2`); it does not reject three or more dynamic sentences.
- Risk: A P3 with four or more sentences can pass the structural validator despite violating the specified format and increasing the risk of exceeding the word/page budget.
- Direction: Enforce exactly two dynamic sentences after the fixed Foundation, using sentence-boundary handling that does not split abbreviations or punctuation inside URLs.
- Non-goals: Do not rewrite the Foundation or change the three-sentence design.
- Acceptance: Tests prove one or three-plus dynamic sentences fail, exactly two dynamic sentences pass, and punctuation edge cases do not create false boundaries.

### JH-016 — P3 guidance does not explicitly enforce the user's first-person voice requirement

- Status: Confirmed as a documentation gap on current main and in the open PR #14 guidance.
- Evidence:
  - The current-main `p3-guidance.md` requires company context, a reason for interest and a potential contribution, but does not explicitly require first-person wording.
  - Its examples use first-person phrasing, but examples alone do not establish a binding generation rule.
  - PR #14 adds an immutable first-person Foundation sentence, but its rules for the two dynamic sentences still do not explicitly require the candidate's first-person perspective.
- Risk: The model can write impersonal company descriptions or generic JD restatements in the dynamic sentences, even when the paragraph begins with a first-person Foundation.
- Direction: State explicitly that P3 must remain in the candidate's first-person voice throughout: the company-alignment sentence must express the candidate's own interest, and the contribution sentence must describe what the candidate could contribute. Avoid detached company summaries or second-/third-person claims.
- Non-goals: Do not require every sentence to begin with “I”; do not make the prose repetitive or force a mechanical template.
- Acceptance: Add positive and negative examples; review fixtures reject impersonal company summaries and JD paraphrases while accepting natural first-person sentences in both English and German.

### JH-017 — PR #14 P3 anti-repetition rule rejects the required target-company name "Manulife"

- Status: Confirmed in the proposed PR #14 diff; not a current-main behavior.
- Evidence:
  - PR #14's P3 validator includes `manulife` in `P2_ONLY_TERMS` and rejects any P3 containing that term.
  - The same validator requires the dynamic company-alignment sentence to name the target company.
  - Therefore, a letter addressed to Manulife cannot satisfy both checks: the required company name is also an unconditional banned term.
  - This conflict was also raised in the existing PR #14 review discussion.
- Risk: The P3 validator rejects a valid application to Manulife even when the name appears only to identify the target employer, not to repeat P2 evidence.
- Direction: Separate target-company identification from repeated candidate evidence. Exempt the exact required target-company name in the company-alignment sentence from the P2 repetition check, while continuing to reject unrelated P2 references and proof points.
- Non-goals: Do not permit P2 achievements, metrics or project details to be repeated in P3.
- Acceptance: Add a Manulife fixture that passes when the required target-company mention is present, plus negative fixtures that still reject references to Manulife as the candidate's prior employer or repeated P2 proof.

### JH-018 — PR #18 removes the standalone Cover Letter routing path

- Status: Historical PR #18-only concern; current main retains the standalone Cover Letter route, so no change is needed.
- Evidence:
  - Current-main `.opencode/agents/job-hunter.md` routes explicit requests for a cover letter or cover-letter PDF to the `cover-letter` skill and its renderer/checker.
  - PR #18's replacement Primary Agent retains job discovery, application, vacancy inspection, interview preparation and company research routes, but has no route for a user directly asking to write, generate, inspect or render a cover letter.
  - The new Agent still mentions cover-letter language rules during application processing, but that does not replace a standalone task route.
- Risk: A user request for a standalone or revised cover letter may not load the correct skill, and the renderer / validation workflow may be bypassed.
- Direction: Restore a narrow route for explicit cover-letter requests to the `cover-letter` skill. Keep it separate from routine Discovery / Apply routing and do not load it unless the user requests cover-letter work or the application workflow requires it.
- Non-goals: Do not change P1–P4 wording, P2 immutability, P3 logic or the cover-letter renderer in this routing fix.
- Acceptance: Agent routing tests or manual scenarios prove standalone cover-letter creation, PDF rendering and revision load the cover-letter skill, while routine job discovery does not load it unnecessarily.

### JH-019 — Config example and README expose stale or unsupported settings

- Status: Confirmed on current main for the listed settings; full config inventory still required.
- Evidence:
  - `job-hunter.config.example.json` includes `common.skipPreviousReport`, `common.technicalKeywords.matchMode`, `applications.scope`, `applications.requireNoAccount`, `applications.requireExternalRedirect`, `applications.screening.germanLevelPolicy`, and `platforms.Indeed.search.filters.language/quickApply`.
  - The active Discovery rules use `common.dedupe.previousRunOnly` / `checkAppliedHistory` defaults and `technicalKeywords.minMatches`; they do not define `skipPreviousReport` or `matchMode`.
  - The active Apply Skill does not define `applications.scope` or `applications.requireExternalRedirect`; the matching and apply scope is governed by the current matched-row workflow and `applications.externalApply`.
  - The active Indeed Discovery instructions do not use language or Quick Apply as search filters; JD language is metadata and one-click channel detection happens on the posting.
  - `README.md` and its translated variants still document obsolete controls. `README.de.md` / `README.zh-CN.md` retain old `applications.scope` language, and the translated config tables continue to expose `technicalKeywords.matchMode`; `README.zh-CN.md` also lists `requireNoAccount` and `requireExternalRedirect`.
  - There is no `job-hunter.config.schema.json` or equivalent central schema in the repository. `check-apply-policy.sh` validates only a small subset of application settings (for example `applications.externalApply` and a few obsolete keys); it is not a full config-key/type validator.
- Risk: Users can change a tracked config option and reasonably expect behavior to change, while the current Agent / Skill / scripts ignore it. The README and example config therefore describe a different system from the active workflow.
- Direction: Complete a config-key inventory against current code and skill references. For every key, mark active, deprecated or unsupported. Remove stale knobs from the example and all README variants, or explicitly implement them only when the user still wants the behavior. Add a central schema or equivalent static validator for required keys, types, enums and unknown/stale keys. Document active `common.dedupe.previousRunOnly` / `checkAppliedHistory` consistently if they remain configurable.
- Non-goals: Do not change matching thresholds, previous-run dedupe semantics, application scope, platform filters or application-channel behavior as part of documentation cleanup.
- Acceptance: Every key in the example config has one active consumer and a documented meaning, or is explicitly marked deprecated with a removal path; all README variants and the example agree with the active Skill/scripts; a static check validates types/required keys and detects unknown/stale config keys.

### JH-071 — Citizenship fields are mapped to the nationality value

- Status: Confirmed on current main.
- Evidence:
  - `job-apply/SKILL.md` distinguishes free-text `applicant.nationality` from country-of-citizenship selections sourced from `applicant.citizenships`.
  - `.opencode/scripts/form-fill.js` has one rule `/(staatsangehörigkeit|nationality|citizenship)/i` that maps both nationality and citizenship labels to the `nationality` key.
  - `.opencode/scripts/form-fill.sh` passes `applicant.nationality` into the profile but does not pass `applicant.citizenships` or a distinct citizenship key.
- Risk: A country-of-citizenship field can receive a nationality adjective (for example, `Chinese`) instead of the configured country option (for example, `China`), or fail to select the correct option. This conflates two distinct candidate facts.
- Direction: Split nationality and citizenship into distinct field mappings. Use `applicant.nationality` only for free-text nationality; use the configured `applicant.citizenships` list for country selections and the explicitly documented citizenship-based yes/no derivation. If a form asks for one country and multiple citizenships are configured without a clear selection rule, leave it unresolved rather than guessing.
- Non-goals: Do not infer citizenship from nationality, residence, phone country or job location; do not change the user's configured citizenship values.
- Acceptance: Fixtures with nationality `Chinese` and citizenship `China` prove the free-text field receives `Chinese` and the country selector receives `China`; missing citizenship data remains unanswered; multi-citizenship selection follows only an explicit configured rule.

### JH-020 — Form pipeline hardcodes China and can truncate a valid local phone number

- Status: Confirmed on current main.
- Evidence:
  - `.opencode/scripts/form-fill.sh` sets `profile.phone_country_code` to the literal `"China"` instead of reading `applicant.phoneCountryCode`.
  - `.opencode/scripts/form-fill.js` independently types `"China"` and selects an option matching China / +86, rather than using the configured country code.
  - `form-fill.sh` normalizes `applicant.phone` with `re.sub(r"^\\+?\\d{1,3}[\\s-]*", "", ...)`; because the leading plus is optional, this removes the first one to three digits even when the configured value is already a local number without a country prefix.
- Risk: A non-China phone country is silently replaced with China, and a local phone number beginning with digits can be truncated before it reaches the form. This contradicts the policy that candidate phone data comes only from config.
- Direction: Pass the configured country code through the generated profile and use it in the selector; remove a phone prefix only when it explicitly matches the configured country calling code (or an explicit leading-plus prefix).
- Non-goals: Do not infer a phone country from the job location or replace a missing configured country with a hardcoded default.
- Acceptance: Tests cover China +86, another country code, a local number without a prefix, a number with an explicit +country prefix, and a missing country code; the resulting country and digits must match config exactly.

### JH-021 — Form-fill profile fabricates candidate answers not present in config

- Status: Confirmed on current main; implementation is in open PR #27.
- Evidence: `.opencode/scripts/form-fill.sh` currently sets:
  - `house_number: "1"` even though no house-number field exists in the tracked candidate config;
  - `place_of_birth` from postal-address city or `applicant.currentCity`, which is not evidence of place of birth;
  - `current_employee: "No"`, `security_clearance: "No"` and `consent: "Yes"` as unconditional literals; the generic consent rule maps privacy / consent / terms labels to that hardcoded answer;
  - `us_person: "No"` based only on the absence of U.S. citizenship, although U.S.-person status is not equivalent to citizenship alone;
  - `resides_in_germany: "No"` whenever `countryOfResidence` is empty or not exactly Germany;
  - `phone_device_type: "Mobile"` without a corresponding candidate-config field;
  - `noticePeriod` defaults to `"30 days"` when absent, and the script then derives a start date from that invented duration, contrary to `job-apply` §5's missing-notice handling.
  - The script initializes `start` from the configured `earliestStartDate`, but whenever the notice-period regex matches it unconditionally replaces that date with today + the parsed duration. Because the missing-period fallback is itself fabricated as `"30 days"`, a valid configured `earliestStartDate` is ignored whenever `noticePeriod` is empty; the policy-required explicit-date fallback can therefore never be reached in that case.
  - The script initializes `start` from the configured `earliestStartDate`, but whenever the notice-period regex matches it unconditionally replaces that date with today + the parsed duration. Because the missing-period fallback is itself fabricated as `"30 days"`, a valid configured `earliestStartDate` is ignored whenever `noticePeriod` is empty; the policy-required explicit-date fallback can therefore never be reached in that case.
- Risk: The pipeline can submit invented or unverified personal/legal answers and availability dates despite the Agent and Apply policy explicitly requiring unknown values to remain unanswered and never be guessed.
- Direction: Populate each field only from a matching explicit config value or a separately approved deterministic derivation. If no authoritative value exists, leave it empty and report it as unmapped / unanswered; never use a fabricated fallback.
- Non-goals: Do not add personal facts to the tracked example config, infer birthplace from residence, invent a notice period, or auto-answer legal declarations.
- Acceptance: Unit fixtures prove missing values remain blank; configured values are copied exactly; residence is answered only when `countryOfResidence` is explicitly present; notice period is used only when configured or when an explicitly valid full-date fallback is provided; house number, birthplace, phone type, current-employee and clearance answers are never synthesized.

### JH-022 — Regression coverage is concentrated on the Apply coverage gate

- Status: Confirmed on current main's tracked test files.
- Evidence:
  - The current-main repository tree contains `.opencode/scripts/test-coverage-guard.sh` as the only tracked test suite.
  - There are no tracked automated tests for Discovery classification / language ordering, config-key validation, scheduler lock and phase orchestration, form-scan / form-fill / upload behavior, or the current Cover Letter renderer and P3 rules.
  - PR #14 adds a P3 unit-test file, but its own PR description states that the test suite has not been executed.
  - PR #18's validation section also states that runtime shell checks and the apply-policy / coverage scripts have not been run.
- Risk: The proposed refactors touch several behavior-critical workflows, but the repository cannot currently prove that most of those workflows remain unchanged after edits.
- Direction: Add focused tests alongside each small implementation PR, using deterministic fixtures and fake page / config inputs. Keep tests close to the behavior they protect; do not introduce a large test framework unless the existing scripts cannot support the required checks.
- Non-goals: Do not treat documentation assertions or file-size reductions as regression tests; do not claim a check passed unless it was executed.
- Acceptance: At minimum, add repeatable coverage for Discovery ordering / matching, config validation, scheduler source phases and locking, form field mapping / candidate-data safety, application coverage / audit semantics, and Cover Letter P1–P4 / P3 validation. Record exact commands and results in each PR.

### JH-023 — Form filler is not scoped to the application form

- Status: Confirmed on current main.
- Evidence: `.opencode/scripts/form-fill.js` inventories every visible `input,select,textarea` on the page (lines 74–111) and runs `fillOne` on every result (line 237). It records each field's `formIndex` but never uses it to select the application form. The Apply instructions require resolving the form that owns the submit control.
- Risk: The filler can populate unrelated search, login, newsletter or other page forms using candidate data.
- Direction: Resolve the application form from its actual submit control and restrict field inventory/filling to that form. If ownership is ambiguous, do not fill.
- Non-goals: Do not change field mappings, candidate values, or submit behavior.
- Acceptance: Fixtures with an application form plus unrelated visible forms prove only application-form fields are touched; ambiguous ownership results in no fill.

### JH-024 — Select fallback can choose an unrelated answer

- Status: Confirmed on current main. Fix PR: [#32](https://github.com/aoda-zhang/Job-hunter/pull/32) removes the positional fallback and adds a focused helper test; browser-level verification remains outstanding.
- Evidence: `.opencode/scripts/form-fill.js` first selected by the configured label, but on failure retried with `selectOption({ index: 1 })`, without checking the option's meaning. This is the same code path described in the later duplicate JH-089; it is one defect, not two.
- Risk: A failed exact match can silently select an unrelated option and submit an incorrect candidate answer.
- Direction: Remove positional fallback. Match only an exact or explicitly approved equivalent option; otherwise leave the field unchanged, report it as skipped/unresolved, and block submission when the field is required. PR #32 implements exact-label-only selection; selected option text/value verification and browser fixtures remain required.
- Non-goals: Do not broaden fuzzy matching or invent an answer when the configured value is unavailable.
- Acceptance: Tests prove exact matches are selected, approved equivalents are selected only under explicit mapping, and unmatched values leave the control unchanged with a clear failure result.

### JH-025 — Upload helper can attach a file to the wrong upload field

- Status: Confirmed on current main.
- Evidence: `.opencode/scripts/form-upload.sh` accepts a label regex and uses it only to click a matching visible control. Its subsequent picker selects the first visible `input[type=file]` (or the first input when none is visible), without associating that input with the requested CV or Cover Letter field. Its verification reports success when any file input has a file, rather than checking that the intended input contains the requested filename. This is the same root cause as the later duplicate JH-092. The Apply workflow requires uploading both documents when both fields are present.
- Risk: On forms with multiple document fields, the helper can attach a CV to the Cover Letter field or vice versa, while its page-wide verification can report success because any file input contains a file.
- Direction: Resolve the file input belonging to the requested upload control/field using its label/for relationship, owning form and nearest upload container. Pass an explicit field identity through selection and verification; verify the intended input specifically contains the requested filename; fail closed when the association is ambiguous.
- Non-goals: Do not change which documents are required, their source paths, or the submit policy.
- Acceptance: A fixture with separate CV and Cover Letter controls proves each file is attached to its matching input; ambiguous or unmatched controls leave all inputs unchanged and return a clear failure.

### JH-026 — Scanner and filler use divergent field-mapping rules

- Status: Confirmed on current main.
- Evidence: `.opencode/scripts/form-scan.js` and `.opencode/scripts/form-fill.js` each define an independent `RULES` array. The scanner recognizes labels including `homepage`, `birthday`, `place of residence` and `sicherheitsüberprüfung`; the filler has no equivalent rules for those labels. The Apply workflow instructs the operator to inspect the scanner's `unmappedRequired` before filling.
- Risk: The scan can classify a required field as mapped even though the filler cannot resolve it. The two copies can also drift further as mappings change.
- Direction: Establish one authoritative mapping definition or generate both scanner and filler behavior from the same shared rules. Ensure scan output represents fields the filler can actually handle.
- Non-goals: Do not broaden candidate answers, infer missing values, or change existing field semantics as part of deduplication.
- Acceptance: A shared fixture set proves scanner and filler agree on every mapped label; every required field reported as mapped is actually fillable from a configured value or explicitly identified as requiring a separate handler.

### JH-027 — Upload helper does not propagate verification failure

- Status: Confirmed on current main.
- Evidence: `.opencode/scripts/form-upload.sh` prints the final verification object but never checks `attached` or exits non-zero when it is false. Its `browse upload` and final `browse execute` commands are piped through `tail` without enabling pipeline failure propagation, so the pipeline status can hide a failing browser command.
- Risk: Automation that relies on the helper's exit status can treat a failed upload or failed verification command as successful. The Skill currently depends on the operator manually interpreting the JSON result.
- Direction: Parse and validate the verification result, return non-zero for failed attachment or verification, and preserve the browser command's failure status. Keep the structured result available for audit.
- Non-goals: Do not retry indefinitely, invoke a native file chooser automatically, or submit the application.
- Acceptance: Tests prove successful attachment returns zero; `attached: false`, malformed verification output and browser-command failure return non-zero with an explicit reason; no failure case can be reported as success based only on the shell exit status.

### JH-028 — Checkbox/radio matching uses the wrong search scope

- Status: Confirmed on current main.
- Evidence: In `.opencode/scripts/form-fill.js`, the checkbox/radio branch resolves an input by `id`, assigns that input itself as `scope`, then searches only its descendants with `querySelectorAll`. An input does not contain itself, so an identified checkbox/radio is not included among the candidates. When no ID exists, the search falls back to the entire document; the supplied field label is not used to constrain the group.
- Risk: Identified checkbox/radio fields cannot be matched by this path, while fields without IDs can cause an option from an unrelated question to be selected.
- Direction: Resolve the actual checkbox/radio group from its associated label or field container, include the control itself when appropriate, and constrain matching to that group. If the group cannot be identified unambiguously, leave it unchanged.
- Non-goals: Do not change the configured answer or introduce broader fuzzy matching.
- Acceptance: Fixtures cover identified single controls, grouped radios, grouped checkboxes and multiple unrelated groups; only the intended group can change, and ambiguous groups remain untouched with a clear result.

### JH-029 — Filler under-reports label-marked required fields

- Status: Confirmed on current main.
- Evidence: `.opencode/scripts/form-scan.js` treats an asterisk and required-language markers in the field label as required. `.opencode/scripts/form-fill.js` sets `required` only from the DOM `required` property or `aria-required="true"`, then builds its `unmappedRequired` output from that narrower flag. The scanner/filler mismatch later recorded as JH-095 is the same detection defect and is consolidated here.
- Risk: A required field marked only in its visible label can be omitted from the filler's `unmappedRequired` report, so downstream handling that relies on the final fill result can miss a submission blocker.
- Direction: Share one required-field detection rule between scan and fill, including visible label markers, and keep the reported required state consistent across both outputs. Preserve the source of the required signal (native attribute, ARIA or the field's own associated label); do not infer requiredness from generic ancestor text.
- Non-goals: Do not infer that every asterisk anywhere in a container marks the field required; use the field's own associated label and explicit required attributes.
- Acceptance: Fixtures cover native `required`, `aria-required`, asterisk labels and localized required markers; scanner and filler report identical required status and never omit an unmapped required field.

### JH-030 — Filler omits required fields with missing configured values from unmappedRequired

- Status: Confirmed on current main.
- Evidence: In `.opencode/scripts/form-fill.js`, `fillOne` adds a required field with an empty profile value to `skipped` with reason `config has no <key>`. The final `unmappedRequired` array is built only from required fields for which `keyOf(f)` returns no mapping. Therefore, a required field with a recognized key but no configured answer is absent from `unmappedRequired`. This is a separate downstream blocker-list defect from JH-029's requiredness detection mismatch; JH-095 duplicated the scanner/filler detection portion of JH-029 and did not establish a third root cause.
- Risk: Downstream handling that checks `unmappedRequired` can miss required questions that have no candidate answer, even though the field was not filled.
- Direction: Build the required-field blocker list from actual fill outcomes and include both unmapped labels and mapped fields whose configured values are missing or whose fill attempt failed. Preserve a clear reason for each blocker.
- Non-goals: Do not fabricate answers or treat an unsuccessful fill as complete merely because a mapping key exists.
- Acceptance: Tests cover required fields with no mapping, a mapping with an empty config value, and a mapped field whose interaction fails; all appear in the blocker output with distinct reasons. Successfully filled required fields do not appear.

### JH-031 — Filler skips ordinary fields without an id

- Status: Confirmed on current main.
- Evidence: In `.opencode/scripts/form-fill.js`, ordinary input handling creates a locator only when `f.id` exists. When the field has no ID, it immediately adds `skipped: no id` and returns, even if the field has a usable `name`. The scanner inventories both `id` and `name` and can therefore identify such a field.
- Risk: Valid fields without IDs are recognized during scanning but never filled, creating avoidable incomplete applications and a mismatch between scanner capability and filler capability.
- Direction: Support stable alternative locators such as a unique `name` within the resolved application form. Require uniqueness and correct form ownership; if no unambiguous locator exists, leave the field unchanged and report why.
- Non-goals: Do not use broad page-wide selectors or select the first matching field when multiple controls share a name.
- Acceptance: Fixtures cover a unique name-only field, duplicate names in separate forms, and an unidentifiable field; only the unique application-form field is filled, while ambiguous cases are skipped with explicit reasons.

### JH-032 — Required marker detection can leak across neighboring fields

- Status: Confirmed on current main.
- Evidence: In `.opencode/scripts/form-scan.js`, `labelOf` falls back to the nearest ancestor's full `innerText` when no explicit, wrapping or ARIA label is found. `isRequired` then treats any asterisk in that returned text as a required marker. The ancestor text can contain labels for multiple sibling fields.
- Risk: An optional field can be marked required because a neighboring field in the same container has an asterisk, producing false blockers and inaccurate application-form reports.
- Direction: Determine required status from the field's own associated label and explicit required attributes. Do not use broad ancestor/container text as evidence of required status; retain container text only as a low-confidence descriptive label if needed.
- Non-goals: Do not weaken native `required` or `aria-required` detection, or infer mandatory status from unrelated page text.
- Acceptance: A fixture with two sibling fields (one required and one optional) inside a shared container proves only the required field is marked required; explicit and localized label markers remain supported when attached to the correct field.

### JH-033 — Coverage gate accepts log-backed outcomes without validating their timestamp

- Status: Confirmed by static inspection of current main; runtime fixture not yet run.
- Evidence: `.opencode/skills/job-apply/SKILL.md` §6 requires `applyAttemptedAt` for `submitted`, `blocked`, `failed` and `skipped` outcomes. In `.opencode/scripts/check-apply-coverage.sh`, the `skipped` branch accepts a matching applications-log row directly (`logged in {"skipped", "failed"}`) without calling `field_ok`. Other log-backed outcomes also bypass the timestamp check: `log_status()` reads status and notes but never validates the log's `Applied at` column, while `evidence_ok` accepts the matching status without `fields.json.applyAttemptedAt`. This matters because §6 separately says successful submissions do not retain the per-job `fields.json` record.
- Risk: The coverage gate can report complete when neither the retained per-job record nor the applications log proves the mandatory attempt timestamp.
- Direction: Validate the timestamp in the authoritative record for each outcome: `fields.json.applyAttemptedAt` where that file is retained, or the applications-log `Applied at` value where the successful-submission workflow intentionally omits it. Keep the storage rule explicit.
- Non-goals: Do not require an `attempts[]` trail for statuses where the Skill does not require one; do not change read-only inspection semantics in this finding.
- Acceptance: Fixtures for Submitted, Skipped, Blocked and Failed fail when their applicable authoritative timestamp is absent and pass when it is present; log-only and fields-backed paths obey the documented storage contract.

### JH-034 — Read-only inspection timestamp requirements contradict each other

- Status: Confirmed documentation-contract inconsistency on current main.
- Evidence: `.opencode/skills/job-apply/SKILL.md` §6 says `applyInspectedAt` is mandatory for `inspected` and that `applyAttemptedAt` is not used for read-only inspection. The same section's read-only handling paragraph later says to set `applyAttemptedAt` from discovery. The coverage gate's `read_only_external_inspection()` checks `applyInspectedAt` and does not require `applyAttemptedAt`.
- Risk: Different Apply runs may write different timestamp fields for the same inspected outcome; the coverage gate and written instructions disagree about which record is canonical.
- Direction: Keep `applyInspectedAt` as the sole timestamp for read-only inspection, remove the contradictory `applyAttemptedAt` instruction, and align all report/update examples.
- Non-goals: Do not add an application attempt for read-only inspection; do not change the `externalApply: false` policy.
- Acceptance: The Skill, coverage gate and a read-only inspection fixture agree: `applyInspectedAt` is required, `applyAttemptedAt` and `attempts[]` are not required.

### JH-035 — Successful submissions discard their required verification evidence

- Status: Confirmed documentation-contract inconsistency on current main.
- Evidence: `.opencode/skills/job-apply/SKILL.md` §4c requires the live-page verification object to be written to the vacancy's `fields.json` before submission, and §6 says the per-item verification object must be stored there. §6 later says a successfully submitted job gets no `fields.json` record and is recorded only in `reports/applications/`. The coverage gate does not inspect a verification object or require proof that every verification item passed.
- Risk: The workflow requires verification before Submit but discards the structured evidence after a successful submission; later audit cannot distinguish a correctly verified submission from a record that merely says Submitted.
- Direction: Preserve a compact immutable verification result for submitted applications in a durable audit location (or explicitly define an equivalent append-only record in the applications log). Update the coverage gate to reject a Submitted outcome without that evidence.
- Non-goals: Do not retain the full inspected field table or unnecessary applicant data for successful submissions; do not weaken the pre-submit live-page verification requirement.
- Acceptance: A successful-submission fixture retains the six per-item verification outcomes and timestamp/association to the vacancy; the coverage gate fails when verification is absent or any item is not pass.

### JH-036 — Coverage gate accepts incomplete attempt entries

- Status: Confirmed by static inspection of current main; runtime fixture not yet run.
- Evidence: `.opencode/skills/job-apply/SKILL.md` §6 defines each `attempts[]` entry with `at`, `url`, `action` and `result`. `check-apply-coverage.sh` `attempts_ok()` checks only that `at` is truthy and at least one of `url` or `action` is truthy; it does not require both fields or a non-empty `result`. Thus an entry missing the action or outcome can satisfy the gate for `blocked` / `failed` rows.
- Risk: Incomplete or non-actionable audit entries can be accepted as proof of a concrete attempt, weakening the required action-by-action trace.
- Direction: Validate the required schema for every entry: parseable timestamp, non-empty URL, allowed action, and non-empty result. Keep any action-specific required fields (such as scan counts) validated separately.
- Non-goals: Do not impose timestamp ordering or retry-count semantics beyond the current documented contract without a separate finding and evidence.
- Acceptance: Fixtures missing each required key independently fail; valid entries for every allowed action pass; scan entries still require the §4e scan fields when used to claim no form/empty page.

### JH-096 — Coverage-guard test deletes fixed-date user report data

- Status: Confirmed by static inspection of the only tracked regression test on current main. Fix PR: [#21](https://github.com/aoda-zhang/Job-hunter/pull/21) is open as Draft; runtime validation is pending.
- Evidence:
  - `.opencode/scripts/test-coverage-guard.sh` hardcodes `DAY="2000-01-01"`, then writes fixtures under `reports/daily/2000-01-01/` and `reports/applications/2000-01-01.md`.
  - Before running, it executes `rm -rf "$REPO/reports/daily/$DAY"` and truncates the application log with `: > "$APPLOG"`.
  - Its EXIT / INT / TERM cleanup again removes the entire date directory and the application log. It does not check whether either path existed before the test or preserve/restore pre-existing content.
- Risk: Running the repository's test command can irreversibly delete a pre-existing daily report tree and application log for that date, including unrelated run folders. Choosing an old fixed date reduces the likelihood but does not make the test non-destructive.
- Direction: Run the test against an isolated temporary repository/worktree or make the coverage script accept an injected reports root and point it at a temporary directory. Never delete or truncate user report paths; if isolation is impossible, fail before writing when any target path already exists and restore all prior state.
- Non-goals: Do not change coverage-gate behavior or test assertions as part of this safety fix; do not add test infrastructure unrelated to filesystem isolation.
- Acceptance: Pre-create sentinel files in the target daily directory and application log, run the test, and prove both remain byte-for-byte unchanged; prove all generated fixtures are removed; prove parallel test runs use independent temporary roots.

### JH-097 — Report-expiry dry run mutates local state

- Status: Confirmed by static inspection of `.opencode/scripts/expire-reports.sh`. Fix PR: [#22](https://github.com/aoda-zhang/Job-hunter/pull/22) is open as Draft; runtime validation is pending.
- Evidence:
  - The script documents `--dry-run` as “show what would happen, change nothing”.
  - Before the dry-run branch, it creates the cache parent and log directory, acquires a filesystem lock, and either clones the report repository into the configured cache or reuses the existing cache.
  - It then runs `git remote set-url` and `git fetch`, which can modify the configured cache and its remote-tracking refs.
  - Inside the dry-run branch it executes `git checkout -B "$BRANCH" "origin/$BRANCH"`, `git reset --hard "origin/$BRANCH"` and `git clean -fdq` before calculating and displaying the proposed expiry.
  - These operations can create cache state, change the cache's origin URL and refs, discard local modifications, and remove untracked files. The lock is also created and removed during the preview. The dry run does not push, but it is not locally read-only.
- Risk: A user can lose local cache changes or untracked files, or have local cache metadata/state changed, while only asking to preview expiry. The script does not directly delete local daily reports or rewrite remote history in dry-run mode.
- Direction: Make dry-run inspection read-only. Calculate expiry from a disposable temporary clone/worktree and keep all lock, fetch, checkout, reset and cleanup operations away from the configured cache; alternatively inspect the remote tree without changing local cache state.
- Non-goals: Do not change expiry policy, retention calculations, or remote history-rewrite behavior in this fix.
- Acceptance: Seed the configured cache with a modified tracked file, an untracked sentinel and a custom origin URL; run `expire-reports.sh --dry-run` and prove the file contents, working tree, origin URL and refs remain unchanged while the proposed expiry output is correct. Also verify that a missing configured cache is not created or populated by dry-run, and that the remote ref/history remain unchanged.


## 4. Additional audit areas — not yet signed off

These areas were identified as needing further inspection. They are not declared defective until evidence is recorded.

| ID | Area | Files / surfaces to inspect | Required outcome |
|---|---|---|---|
| JH-A01 | Discovery architecture | job-discovery/SKILL.md, references/step-1-collect.md, step-2-merge-filter.md, step-3-jd-review.md, platform references | Static source review complete: JH-008, JH-009, JH-011, JH-072 and JH-074 recorded; JH-012 is historical PR #18-only; regression fixtures remain in A08 |
| JH-A02 | Cover Letter rules | cover-letter/SKILL.md, references/structure.md, p3-guidance.md, jd-analysis.md, fields.md, review.md, render scripts | Static source review complete: JH-016 and JH-076–JH-079 are current-main findings; PR #14 contains the hybrid P3 validator and focused tests for JH-076–JH-078, but its word-budget boundary has a documented mismatch (German A2 lower bound) and its test suite remains unexecuted; JH-014, JH-015 and JH-017 are historical PR #14-only findings |
| JH-A03 | Scheduler and phases | daily-run.sh, apply-schedule.sh, opencode.json, primary agent, canonical skills and phase environment variables | Static review complete: JH-048 / JH-049 are combined in PR #31 (source selection and platform-scoped halts); JH-061 / JH-062 are in PR #33 (report readiness and transport recovery); JH-063 is in PR #34 (job-audit completion and integrity validation). Scheduler fixtures remain unexecuted locally; PR #34 still needs the per-title `New after dedupe` total reconciled to `unique`. JH-052–JH-064 remain recorded; JH-059 is conditional on overlapping runs; JH-064 applies only to combined-source wrapper invocations; JH-P01 is superseded by JH-064; JH-065 is not a current defect; JH-050 / JH-066 are user-confirmed behavior |
| JH-A04 | Config schema | job-hunter.config.example.json, config readers, validators, scripts and docs | Static inventory complete: JH-010 account-policy mismatch, JH-019 stale / unsupported keys and missing central schema, JH-075 missing `excludeWords` contract; config validation fixtures remain in A08 |
| JH-A05 | Deterministic form pipeline | form-scan.js, form-fill.js, shell wrappers and form references | Static review complete: JH-020, JH-021, JH-023–JH-046, JH-071, JH-084, JH-093 recorded; JH-021 remediation is in PR #27; JH-024 positional fallback removal is in PR #32; JH-089 consolidated into JH-024, JH-092 into JH-025, and JH-095 into JH-029 / JH-030; browser interaction fixtures remain open in A08 |
| JH-A06 | Application audit and reports | job-index-and-audit.md, daily-report-format.md, audit/coverage/report scripts | Static review complete: JH-063 validator and completion contract are in PR #34; JH-068–JH-070 recorded; JH-069 Desktop filtering is in PR #24; JH-068 source and destination protections are consolidated in PR #28; JH-070 local-only fields.json is in PR #26. Review the final publisher diff across #23, #24, #26 and #28 before merge |
| JH-A07 | Feed feature removal | Feed scripts, Skills, references, config, launchd scheduling, report outputs and README sections | Implemented in PR #20 (merged 2026-12-12). Feed workflows and active references were removed; local macOS scheduler / legacy LaunchAgent verification remains |

**Pre-removal baseline (2026-12-12):** Before PR #20, the tree contained the Feed runner, two discoverable Feed Skills, config keys, a dedicated LaunchAgent, report sections and Agent / README instructions. PR #20 removed these tracked artifacts and active workflows. A recursive current-main tree check now finds no Feed-named paths or Feed Skill directories. The only remaining verification is local macOS confirmation that the one-time legacy LaunchAgent has been removed; do not reintroduce Feed workflows or references.
| JH-A08 | Local regression checks | scripts, fixtures and run traces | Initial inventory found only test-coverage-guard.sh (16 cases). JH-096 / JH-097 are merged in #21 / #22. Focused fixtures are in #23 (publisher allowlist), #24 (Desktop copy), #26 (local-only applicant fields), #27 (form profile), #28 (private publish paths), #29 (Cover Letter batch), #31 (source selection and platform halts), #32 (exact dropdown selection), #33 (report readiness / transport recovery) and #34 (job-audit integrity validator). PR #25 and #30 were closed as superseded by the consolidated #28 and #31. macOS zsh suites remain unexecuted locally. Remaining material gaps: previous-run dedupe end-to-end proof (JH-063), browser form interaction and execution of the existing P3 validator tests (PR #14, including the requested German A2 word-budget boundary case). Do not create another per-letter validator or a second general report-integrity suite. |
| JH-A09 | Agent defaults and runtime | .opencode/opencode.json, agent files, scheduler CLI invocations | Static source review complete: JH-P02 confirms the project default depends on an untracked global `orchestrator`; scheduled entrypoints explicitly select job-hunter; clean-runtime verification remains |
| JH-A10 | Documentation and references | README variants, plugin docs, all Skill/Reference links and scripts | Static documentation / link review complete: JH-009, JH-019, JH-048, JH-049, JH-050, JH-070, JH-083, JH-087 and JH-088 record policy, schedule and path drift; relative-link scan across all 34 Markdown files found no additional missing links; documentation fixes remain separate implementation work |
| JH-A11 | OpenCode documentation and runtime conformance | Config schema, Agents, Skills, plugins, CLI commands and all OpenCode-facing docs | Refreshed against current official Config, Agents, Skills, Plugins and V2 server-plugin docs / schema on 2026-12-12. Static checks confirm `$schema`, `experimental.todo`, plugin package/options shape, Agent frontmatter and Skill directory layout are documented; default-agent existence/visibility requirement confirms JH-P02; Session API contract confirms JH-085; transform reload and unload cleanup contracts confirm JH-090 / JH-094; transform ordering confirms JH-086 remains withdrawn. Feed instructions and discoverable Feed Skills were removed in PR #20. Full local schema validation, clean-environment discovery, installed-SDK type-check and runtime checks remain outstanding. |

### JH-P01 — source-specific scheduler sessions reuse one report folder

- Status: Superseded by JH-064; not a separate open finding. Its combined-run report-ownership concern is retained in JH-064, including the unverified runtime overwrite behavior.
- Evidence:
  - `.opencode/scripts/daily-run.sh` defaults `JOB_HUNTER_PHASES` to `linkedin,indeed`; when both are enabled in one invocation, it creates one `JOB_HUNTER_RUN_STAMP` and reuses it for the LinkedIn cycle and the later Indeed cycle.
  - Both source-specific Discovery prompts target the same `reports/daily/YYYY-MM-DD/YYYY-MM-DD-HHMM/report.md` path.
  - `.opencode/scripts/apply-schedule.sh` normally installs separate launchd jobs with `JOB_HUNTER_PHASES=linkedin` and `JOB_HUNTER_PHASES=indeed`, so those scheduled invocations receive separate run stamps. The shared-folder concern applies to combined/manual wrapper invocations, not the normal separately scheduled jobs.
  - The report format defines one report containing source sections.
- Risk: If the Indeed Discovery session treats the existing report as a new report and overwrites it, LinkedIn results and application updates could be lost. If it intentionally updates the same report, the current instructions should make that preservation contract explicit.
- Remaining verification is tracked only under JH-064: reproduce the combined two-source run and verify that LinkedIn rows, statuses, notes, audit entries and source order survive the Indeed Discovery update. Do not maintain a duplicate acceptance path here.

### JH-P03 — simultaneous launchd source schedules may cause one source run to be rejected

- Status: Superseded by JH-065 after the user's operating schedule clarification; not a current-workflow defect.
- Evidence:
  - `.opencode/scripts/apply-schedule.sh` installs separate launchd jobs for LinkedIn and Indeed, each invoking `.opencode/scripts/daily-run.sh`.
  - `daily-run.sh` uses one shared `reports/runs/.daily-run.lock`; if another invocation is active, the new invocation exits with code 3 rather than waiting or queueing.
  - The schedule generator accepts independent times for the two jobs and does not visibly enforce a minimum gap between them.
- Risk: If LinkedIn and Indeed are configured for the same or overlapping start times, one source may be rejected by the lock and not retried automatically.
- No implementation work is planned under the current operating schedule: LinkedIn and Indeed are not run concurrently, and Indeed runs once on weekends. Revisit only if the configured schedule or observed run duration changes. Preserve the single-browser lock.

### JH-P02 — Project default agent depends on an untracked global orchestrator

- Status: Confirmed project-local configuration gap; runtime impact depends on whether the user's global OpenCode configuration supplies `orchestrator`.
- Evidence:
  - `.opencode/opencode.json` sets `default_agent` to `orchestrator`.
  - The tracked `.opencode/agents` directory contains `job-hunter.md` but no `orchestrator.md`; the repository does not define an `orchestrator` agent under `agents` in the config either.
  - `.opencode/scripts/daily-run.sh` explicitly invokes `opencode run --agent job-hunter`; the feed entrypoint is in the removal scope.
  - `README.md` instructs users to select the `Job Hunter` primary agent in the OpenCode UI.
  - The current [OpenCode Agents documentation](https://opencode.ai/docs/agents) states that the selected default must exist, be visible, and support primary use; otherwise OpenCode falls back to `build`, then the first visible primary-capable agent. The current [configuration documentation](https://opencode.ai/docs/config) defines `default_agent` as the default primary agent. A global agent file can supply the missing project-local agent, but that dependency is not tracked in this repository.
- Risk: A clean clone without a global `orchestrator` opens interactive sessions with the fallback `build` agent instead of the intended Job Hunter workflow. Scheduled entrypoints are unaffected because they pass `--agent job-hunter` explicitly.
- Direction: Make the project default self-contained: either set `default_agent` to the tracked `job-hunter` primary agent or add the intended `orchestrator` as a tracked primary agent. Do not rely on an undocumented user-global agent for normal repository behavior.
- Required verification: Test in a clean OpenCode environment with no global `orchestrator`; confirm the configured project default is selected without fallback warnings. If the project intentionally relies on a global orchestrator, document and validate that dependency explicitly.

## 5. Proposed implementation PR sequence

Each PR must remain independently reviewable and must not depend on unmerged work unless explicitly stated.

| Sequence | Proposed PR | Scope | Dependency |
|---|---|---|---|
| 0 | Audit baseline (this PR) | Agree on findings, invariants, acceptance criteria and review protocol | None |
| 1 | Complete LinkedIn Feed removal | Delete the Feed runner, Skills/references, config, LaunchAgent scheduling, report/publisher/expiry handling, Feed-only dedupe exceptions, docs and tests; verify no residuals | PR 0 accepted; user explicitly requested full removal |
| 2 | Primary Agent routing cleanup | Remove duplicated Discovery/Apply detail; keep routing and global constraints | PR 0 accepted; Feed removal may be separate |
| 3 | Apply reference extraction | Split Apply Skill into focused on-demand references; preserve behavior and every original rule | PR 0 accepted; can follow PR 2 |
| 4 | Apply policy / scheduler consistency | Update checker, continuation wording and example config after schema verification | PR 3 |
| 5 | Discovery audit and cleanup | Only implement confirmed duplication/loading issues from JH-A01 | Separate audit result |
| 6 | Cover Letter audit and cleanup | Only implement confirmed duplication/contradiction; preserve user-approved content | Separate audit result |
| 7 | Config/schema consolidation | Remove or migrate stale keys only with compatibility tests and explicit migration notes | JH-A04 complete |
| 8 | Local regression checks | Add focused local fixtures and one simple command to run them; no CI service or token-measurement project | Relevant behavior fixes merged |

If review shows that two changes cannot be independently validated, combine them only with a documented reason. Do not combine merely to reduce PR count.

## 6. Mandatory PR review protocol

Every implementation PR must include the following sections in its description.

### A. Finding traceability

- Finding ID(s) addressed.
- Exact file/section before the change.
- Exact new location after the change.
- Any deleted rule and the reason it is safe to delete.
- Any behavior intentionally changed, with explicit approval reference.

### B. Regression comparison

Review old and new behavior, not just the diff:

- Discovery: same source inputs, filters, match results and ordering.
- Apply: same eligibility, channel behavior, safety gates, form mapping, attempt records and report semantics.
- Scheduler: same schedules and source cycles; continuation behavior accurately documented.
- Config: old/new field meaning and compatibility explicitly checked.
- References: every link resolves and each reference is loaded only when needed.

### C. Required validation evidence

- Relevant unit/integration tests and fixtures.
- Policy checker and coverage gate.
- Shell syntax checks for changed scripts.
- JSON/schema validation for config changes.
- Static searches for stale keys, duplicate rules and broken references.
- A manual scenario matrix for workflows without automated tests.
- Explicit list of checks not run and why.

### D. Reviewer verdict

For every finding, record one of:

- PASS — requirement satisfied and evidence attached.
- FAIL — regression, missing rule or insufficient evidence; do not merge.
- N/A — not applicable, with reason.

A PR is not ready to merge while any required item is FAIL or lacks evidence.

## 7. Baseline review matrix

| Finding | Implementation destination | Required review |
|---|---|---|
| JH-001 | Primary Agent routing PR | Compare old Agent rules against all owning Skills; no lost global constraint |
| JH-002 | Apply extraction PR | Section-by-section rule inventory; on-demand loading verified |
| JH-003 | Scheduler consistency PR | Manual and scheduled scenarios; continuation cap and incomplete status |
| JH-004 | Discovery/Apply ordering tests | Per-Discovery English/German/Other ordering; no cross-source queue |
| JH-005 | Policy checker PR | Positive and negative checker tests |
| JH-006 | No implementation | Withdrawn as duplicate; consolidated into JH-010 |
| JH-007 | Apply extraction PR | Report status and audit semantics preserved exactly |
| JH-008 | Agent / Discovery policy alignment PR | Source-scoped scheduler lifecycle and per-Discovery language ordering; no cross-source queue |
| JH-009 | Discovery language-rule clarification PR | Language does not affect classification; it only orders matched rows after classification |
| JH-010 | Config / account-creation safety PR | Never enable registration with empty credentials; validate the explicit fallback contract |
| JH-011 | Discovery instruction deduplication PR | One authoritative location per matching rule; prove identical classification results |
| JH-012 | No implementation | Historical PR #18-only concern; current main already retains the manual-run lock check |
| JH-013 | Apply completion-policy PR | Separate one-time trace audit retry from manual coverage loop; retain bounded scheduled behavior |
| JH-014 | No implementation | Historical PR #14-only finding; not present on current main |
| JH-015 | No implementation | Historical PR #14-only finding; not present on current main |
| JH-016 | P3 guidance / review PR | Enforce first-person voice throughout dynamic P3 content without repetitive sentence starts |
| JH-017 | No implementation | Historical PR #14-only finding; not present on current main |
| JH-018 | No implementation | Historical PR #18-only finding; current main retains the standalone Cover Letter route |
| JH-019 | Config / README consolidation PR | Remove or implement stale settings; align every example key with an active consumer |
| JH-020 | Form pipeline phone-data fix | Use configured phone country and preserve local digits during normalization |
| JH-021 | Form pipeline candidate-data safety fix | Never fabricate house number, birthplace, employment, clearance or residence answers |
| JH-022 | Regression test coverage PRs | Add behavior-level tests for Discovery, config, scheduler, form pipeline, audit and Cover Letter |
| JH-023 | Form pipeline safety fix | Restrict filling to the application form; prove unrelated forms remain untouched |
| JH-024 | Form pipeline select matching fix | Remove positional fallback; never select an unverified option |
| JH-025 | Form pipeline upload-target fix | Associate each file with its intended upload field; verify the matching input |
| JH-026 | Form mapping contract fix | Use one authoritative mapping source; scanner must not overstate filler capability |
| JH-027 | Form upload failure-propagation fix | Return non-zero on failed upload/verification and preserve browser command errors |
| JH-028 | Checkbox/radio group matching fix | Match within the correct group and never fall back to unrelated page-wide options |
| JH-029 | Required-field detection consistency fix | Share required detection so label-marked mandatory fields are not omitted |
| JH-030 | Required-answer blocker reporting fix | Include mapped required fields with missing values or failed fills in blocker output |
| JH-031 | Stable field locator fix | Support unique name-based locators when fields have no id; fail closed on ambiguity |
| JH-032 | Required-marker association fix | Associate label markers with their own field, not shared ancestor text |
| JH-033 | Apply timestamp contract enforcement | Require applyAttemptedAt wherever the Skill mandates it, including log-backed coverage paths |
| JH-034 | Read-only inspection timestamp contract fix | Use applyInspectedAt consistently; do not treat inspection as an application attempt |
| JH-035 | Submitted verification evidence retention | Preserve durable per-item pre-submit verification evidence and require it in the coverage gate |
| JH-036 | Attempt-entry schema validation | Require timestamp, URL, action and result for every attempts[] entry |
| JH-037 | Duplicate report-row coverage | Prevent one application-log outcome from satisfying duplicate vacancy rows |
| JH-038 | Retry outcome precedence | Ensure a later explicit retry outcome supersedes stale historical status for coverage |
| JH-039 | Stable vacancy identity for coverage | Match outcomes by canonical vacancy identity; reject incomplete or colliding company/title matches |
| JH-040 | Escape-aware Markdown table parsing | Parse escaped pipe characters without shifting report or application-log columns |
| JH-041 | Exclude manual-review rows from apply coverage | Do not count unresolved review candidates as matched vacancies requiring an application outcome |
| JH-042 | Validate application evidence timestamps | Require parseable ISO date-times for inspection, attempt and per-step evidence timestamps |
| JH-043 | Scope extra-folder deduplication by vacancy identity | Do not treat matching role titles at different employers as duplicate folders |
| JH-044 | Fail closed when independent trace audit is unavailable | Do not treat an unavailable trace audit as a non-triggered successful audit |
| JH-045 | Enforce trace-audit retry completion | Do not let the coverage gate erase a failed or incomplete retry of audit-flagged blocked rows |
| JH-046 | Exclude manual-review candidates from trace-audit metrics | Keep unresolved review candidates out of the blocked-rate denominator and matched count |
| JH-047 | No implementation | Withdrawn after user clarification; do not implement the original global-stop behavior |
| JH-048 | Scheduler source-lifecycle isolation | A skipped source must not resolve reports, start Apply, audit, retry, publish or copy |
| JH-049 | Platform-scoped trust halts | A platform halt must not suppress the independent platform |
| JH-050 | No implementation | Preserve previous-run `job-audit.md` dedupe; clarify README wording only |
| JH-051 | Scheduler regression tests | Test source isolation and platform halt behavior independently |
| JH-052 | Pending bot-check retry state | Retry pending third-party bot-checks before treating Blocked as terminal |
| JH-053 | No-open skip timestamp contract | Distinguish decision-time skip metadata from actual application-attempt timestamps |
| JH-054 | Coverage section allowlist | Include Needs registration / login rows in matched-vacancy coverage |
| JH-055 | Stable per-vacancy artifact identity | Prevent same-company / same-title postings with distinct IDs from sharing folders or trace evidence |
| JH-056 | Cover-letter vacancy binding | Bind saved JD and generated letter to the exact canonical posting identity |
| JH-057 | Cross-source duplicate exclusion | Ensure mirrored postings cannot enter Apply twice when they represent one vacancy |
| JH-058 | Multi-city vacancy identity policy | Keep distinct postings separate; collapse city variants only when canonical identity proves they are one vacancy |
| JH-059 | No implementation under current schedule | Conditional lock race; retain the simple guard and revisit only if overlapping runs become real |
| JH-060 | Scheduler run-folder propagation | Pass the collision-suffixed run folder consistently from Discovery to Apply |
| JH-061 | Discovery transport recovery | Align LinkedIn and Indeed recovery when the CLI exits but the server session completes |
| JH-062 | Discovery readiness validation | Require a complete, valid report before treating Discovery as successful |
| JH-063 | Previous-run audit integrity | Reject incomplete `job-audit.md` artifacts as authoritative dedupe data |
| JH-064 | Combined-source report ownership | Define a single writer or explicit merge for combined-source invocations; conditional path only |
| JH-065 | No implementation under current schedule | Preserve the lock's visible refusal behavior; no queue or scheduler redesign |
| JH-066 | No implementation | Preserve manual catch-up for interrupted Apply work |
| JH-067 | Feed feature removal PR | Delete all Feed scripts, Skills, config, schedules, outputs, docs and test references |
| JH-068 | Publisher private-path exclusion | Remove private application logs and run data from report remotes |
| JH-069 | Desktop report artifact allowlist | Copy only intended report deliverables, not internal trace files |
| JH-070 | Published applicant-data minimization | Keep raw `fields.json` local; publish only sanitized non-sensitive data |
| JH-071 | Citizenship / nationality mapping | Map country-of-citizenship fields from the configured citizenship list |
| JH-072 | Discovery dedupe source clarification | Remove undefined `appliedOn` references; use only approved active sources |
| JH-074 | Config-driven LinkedIn filter verification | Derive active-filter checks from effective configuration |
| JH-075 | Config contract for `excludeWords` | Add the key to the tracked config contract or remove unsupported references |
| JH-076 | Full-stack JD-grounded alignment | Require only technologies actually grounded in the target JD |
| JH-077 | P3 word-budget enforcement | Enforce language-specific P3 boundaries in the automated checker |
| JH-078 | P3 target-company validation | Require the correct target company in P3 |
| JH-079 | Batch validation exit status | Make unreadable cover-letter inputs fail the batch command |
| JH-082 | Form / Cover Letter / report regression fixtures | Add behavior-level fixtures for uncovered critical pipelines |
| JH-083 | Plugin documentation path cleanup | Correct stale disabled-plugin paths and active-plugin claims |
| JH-084 | Deterministic configured-answer mapping | Implement supported configured form answers and align scanner/filler identity |
| JH-085 | OpenCode Session API conformance | Remove undocumented session-method probes and use documented APIs only |
| JH-086 | No implementation | Withdrawn after official V2 transform contract check |
| JH-087 | README scheduler model | Describe separate LinkedIn and Indeed scheduled invocations accurately |
| JH-088 | German README schedule keys | Document the actual source-specific schedule settings |
| JH-089 | No implementation | Withdrawn as duplicate of JH-024 |
| JH-090 | OpenCode model-transform startup refresh | Reload once after initial ranking cache population |
| JH-091 | OpenCode ranking-cache invalidation | Fingerprint all ranking inputs, not only provider/model IDs |
| JH-092 | No implementation | Withdrawn as duplicate of JH-025 |
| JH-093 | Calendar-aware notice-period arithmetic | Add calendar months with an explicit end-of-month rule |
| JH-094 | OpenCode plugin timer cleanup | Cancel delayed model-refresh timers on plugin unload |
| JH-095 | No implementation | Withdrawn as duplicate of JH-029 / JH-030 |
| JH-096 | Regression-harness filesystem isolation | Run fixtures under isolated temporary paths; preserve pre-existing report data |
| JH-097 | Expiry dry-run cache safety | Preview expiry without resetting or cleaning the configured cache |
| JH-P02 | Project default-agent self-containment | Select a tracked primary agent or track the intended orchestrator; verify in a clean environment |
| JH-P01 | No implementation | Superseded by JH-064; combined-source report ownership is tracked there |
| JH-P03 | No implementation | Superseded by JH-065 after the sequential-schedule clarification |

### JH-037 — Coverage gate does not detect duplicate report rows reusing one outcome

- Status: Confirmed on current main.
- Evidence: `.opencode/scripts/check-apply-coverage.sh` parses every eligible daily-report row into `report_rows`, then evaluates each row independently. For each row, `log_status(company, title)` searches the same applications log and returns a matching status; there is no consumed-record tracking or duplicate-vacancy check. Therefore, two duplicate rows with the same company/title can both reuse one `Submitted` log row and each increment `attempted`, allowing the coverage gate to pass without two independently evidenced outcomes. The report parser also does not enforce unique vacancy identity.
- Risk: Duplicate rows can inflate attempted coverage and conceal a missing application outcome. This undermines the gate's guarantee that every matched vacancy has its own recorded result.
- Direction: Normalize a stable vacancy identity and reject or explicitly reconcile duplicate report rows before coverage counting. Ensure one application-log outcome cannot satisfy multiple distinct report rows; preserve legitimate same-company, different-role vacancies.
- Non-goals: Do not deduplicate solely by company name or use fuzzy title matching as proof that two vacancies are identical.
- Acceptance: A fixture with two identical company/title rows and one matching Submitted log entry must fail or be explicitly reconciled; two distinct roles at the same company must remain independently countable.

### JH-038 — Historical Submitted log rows override later retry outcomes

- Status: Confirmed on current main.
- Evidence: Apply Skill §1 permits a previously submitted vacancy to be retried when the user explicitly requests it. The applications log is append/merge-only and §6 says never delete rows. In `.opencode/scripts/check-apply-coverage.sh`, `log_status()` scans matching log rows and immediately breaks when it encounters `submitted`. It does not select the latest matching outcome or distinguish an earlier submission from a later explicit retry. Thus an older Submitted row can satisfy coverage even when a later matching retry row is Failed or Blocked.
- Risk: A failed explicit retry can be reported as covered by a stale historical success, masking the latest outcome and making the coverage gate misleading.
- Direction: Define log event ordering and vacancy identity; resolve the authoritative outcome using the latest valid event (or a separate immutable event history plus explicit current-state projection). Preserve historical submission evidence without allowing it to override a later retry result.
- Non-goals: Do not delete historical application events or treat unrelated same-company roles as the same vacancy.
- Acceptance: A fixture with an earlier Submitted row followed by a later Failed/Blocked retry for the same vacancy must not pass as Submitted; a later successful retry must resolve to Submitted; separate roles must remain independent.

### JH-039 — Coverage outcomes are matched without a stable vacancy identity

- Status: Confirmed on current main.
- Evidence: `.opencode/scripts/check-apply-coverage.sh` parses the report row's URL, company, title and section, but `log_status(company, title)` matches application-log rows using only normalized company and title. It does not compare the report URL, source or location, although the daily-report format defines within-run vacancy identity using canonical URL, or `source + company + title + location` when no canonical URL exists. More seriously, `log_status()` treats an empty company or title on a log row as a wildcard (`not c or not row["company"]`, and the equivalent title condition), so an incomplete Submitted row can match unrelated vacancies. The normalization also removes punctuation, collapsing distinct titles such as `C++ Developer` and `C# Developer` to the same normalized text.
- Risk: One outcome can be lent to a different vacancy, including a different location, source or technically distinct title. A malformed log row with missing identity fields can falsely cover otherwise unrelated report rows.
- Direction: Resolve outcomes using a stable vacancy identity: canonical job URL/ID where available; otherwise the documented source, company, title and location tuple. Reject incomplete identity records instead of treating missing fields as wildcards. Preserve meaningful title characters during normalization and fail closed on ambiguous matches.
- Non-goals: Do not treat every same-company/same-title posting as identical; do not merge distinct locations or job URLs solely because their display titles match. Cross-platform duplicates may share an outcome only when the canonical vacancy identity confirms they are the same job.
- Acceptance: (1) Same company/title at different locations or canonical URLs cannot share one Submitted log row. (2) A log row missing company or title cannot match any report row. (3) `C++ Developer` and `C# Developer` remain distinct. (4) The same canonical vacancy represented across platforms is reconciled once, not double-counted.

### JH-040 — Markdown table parsing does not respect escaped pipe characters

- Status: Confirmed on current main.
- Evidence: `.opencode/scripts/check-apply-coverage.sh` implements `cells_of(line)` as `line.strip().strip("|").split("|")`. This splits on every pipe, including a Markdown-escaped pipe (`\\|`) that belongs inside a cell. The helper is used for both the daily report and applications log. A valid table cell containing an escaped pipe therefore creates extra columns and shifts positional reads such as company, Apply form, title, status or Notes.
- Risk: A legitimate company name, title or note containing a pipe can cause the gate to read the wrong columns, fail to match valid evidence, or associate a status with the wrong vacancy.
- Direction: Replace the raw split with an escape-aware Markdown table-cell parser (or a narrowly defined parser for the repository's table format) and use the same parsing contract for both files.
- Non-goals: Do not introduce a full Markdown rendering dependency if a small deterministic parser covers the supported table syntax; do not silently normalize malformed rows into valid evidence.
- Acceptance: Add fixtures with escaped pipes in report Notes/title/company and application-log Notes/company/title; assert the expected columns remain intact and the correct vacancy outcome is resolved.

### JH-041 — Coverage gate counts manual-review candidates as matched vacancies

- Status: Confirmed on current main.
- Evidence: `.opencode/skills/job-discovery/references/daily-report-format.md` §7 defines `Needs manual review` as a section for unresolved checks, explicitly says an unknown check never becomes a match and that review rows are never saved, and requires the same table format as Matched jobs. In `.opencode/scripts/check-apply-coverage.sh`, `SKIP_SECTION` excludes several non-application sections but does not include `Needs manual review` (or its localized heading). The parser therefore accepts its same-format numeric rows into `report_rows`; their Apply form is then classified as no outcome and reported as unattempted matched vacancies.
- Risk: A legitimate review candidate can make the apply-coverage gate fail even though it was never a matched vacancy and must not be applied. This can block completion for the wrong population and encourage incorrect status edits.
- Direction: Make the coverage parser's in-scope section allowlist explicit: include only matched source sections and confirmed agency/third-party postings, plus the global Submitted section; exclude Needs manual review, legacy Feed-sourced rows, Blocked/help queues, and Excluded jobs. Handle translated section headings through a stable section identifier or an explicit localized heading map.
- Non-goals: Do not exclude confirmed third-party postings or the global Submitted section; both contain matched vacancies that require coverage accounting.
- Acceptance: A report fixture with one matched row and one same-format Needs manual review row must count only the matched row. Repeat with the localized review heading. Confirmed agency rows and global Submitted rows must remain in scope.

### JH-042 — Coverage gate accepts malformed timestamps as valid evidence

- Status: Confirmed on current main.
- Evidence: The Apply Skill defines `applyAttemptedAt`, `applyInspectedAt` and each `attempts[].at` as ISO date-time values. In `.opencode/scripts/check-apply-coverage.sh`, `field_ok()` checks only whether `applyAttemptedAt` is truthy; `attempts_ok()` checks only whether each `at` value is truthy; and `read_only_external_inspection()` checks only whether `applyInspectedAt` is truthy. None parses or validates the timestamp format. Values such as `"yesterday"` or `"not-a-time"` therefore satisfy the current presence checks.
- Risk: Invalid or fabricated timestamps can pass the coverage gate as if they were valid chronological evidence, weakening auditability and making retry ordering unreliable.
- Direction: Validate all required timestamp fields against one documented ISO-8601/RFC-3339-compatible contract before accepting evidence. Reject malformed values; do not add ordering or retry-count constraints unless separately specified.
- Non-goals: Do not require timestamp ordering across different action types in this change; do not reject valid timezone offsets or otherwise change the accepted timezone policy without documenting it.
- Acceptance: Add negative fixtures for malformed `applyAttemptedAt`, `applyInspectedAt` and `attempts[].at`; add positive fixtures for valid ISO timestamps with timezone offsets. A malformed timestamp must not satisfy coverage.

### JH-043 — Extra-folder coverage deduplication ignores the employer

- Status: Confirmed on current main.
- Evidence: In `.opencode/scripts/check-apply-coverage.sh`, `used_roles` is built as a list of role titles only (lines 479–480). When processing folders with `jd.txt` that were not claimed by a report row, the script skips a folder if `title_match_loose(info["role"], role)` matches any title in `used_roles` (lines 482–486). This comparison does not include company, canonical URL or another vacancy identifier. Therefore, an unclaimed folder for Company B can be silently treated as a duplicate of a report-claimed folder for Company A solely because both roles have the same title.
- Risk: A distinct vacancy folder can be omitted from `extra_total` and from `unattempted`, allowing coverage to pass without any outcome for that vacancy.
- Direction: Deduplicate folders using the same stable vacancy identity as report/log matching. At minimum, require company identity as well as role-title compatibility; prefer canonical URL/job ID when available. Ambiguous matches must not silently suppress a folder.
- Non-goals: Do not count a second folder for the same vacancy twice when it is genuinely an alias/duplicate; do not treat same-title roles at different companies as duplicates.
- Acceptance: With a report row and JD folder for Company A / Senior Frontend Engineer plus an unclaimed JD folder for Company B / Senior Frontend Engineer, the Company B folder must be counted and must fail coverage until it has its own valid outcome. A true duplicate folder for the same vacancy must still be reconciled once.


### JH-044 — Scheduler suppresses independent trace-audit failures

- Status: Confirmed on current main.
- Evidence: `.opencode/scripts/audit-run-trace.py` returns exit code 2 and writes `audit/trace.json` with only `{"status":"unavailable"}` when the OpenCode database cannot be read (lines 309–313). In `.opencode/scripts/daily-run.sh`, both platform apply paths invoke `run_trace_audit "$folder" "$apply_start" || true` (LinkedIn and Indeed apply sections), explicitly discard that non-zero exit. The subsequent `audit_triggered()` reads the trace JSON and prints `false` whenever `data.get("triggered")` is absent; it does not check `status == "ok"`. Thus an unavailable audit is treated the same as a completed audit that found no retry-worthy rows. The normal Coverage Gate can then pass using report/log/fields evidence without the independent browser-trace review having run.
- Risk: The scheduled workflow can finish with a nominally passing coverage gate while the mandatory independent trace audit never verified blocked-row attempt depth. This weakens the safeguard against shallow or fabricated blocked outcomes, especially when structured records alone look complete.
- Direction: Treat trace-audit status as a three-state result: completed/no retry, completed/retry triggered, and unavailable/failed. On unavailable/failed, do not silently continue as if no retry was triggered; mark the phase incomplete or explicitly report the audit failure and require a safe recovery path. Keep the coverage gate as an additional, separate check.
- Non-goals: Do not retry applications merely because the local audit database is temporarily unavailable; do not turn a trace infrastructure failure into a claim that the vacancy itself is blocked.
- Acceptance: Simulate missing/unreadable OpenCode DB and malformed trace JSON. The scheduler must not report the audit as successful or silently skip its required review. A completed audit with `triggered: false` must still proceed normally; `triggered: true` must preserve the single audit retry round.

### JH-045 — Scheduler ignores the trace-audit retry exit status

- Status: Confirmed on current main.
- Evidence: In `.opencode/scripts/daily-run.sh`, when `audit_triggered()` returns true, the scheduler calls `retry_thin_phase` and immediately sets `attempt=1` without capturing or checking the function's exit status (LinkedIn and Indeed paths). The script has `set -u`, but not `set -e`, so a non-zero `opencode run` result returned by `retry_thin_phase` does not stop execution. The scheduler then runs only `check_phase_coverage`. That gate checks whether each row has a structured application outcome; a blocked row with valid notes/attempt evidence can pass it even when the independent trace audit explicitly classified its attempt as thin and the corrective retry failed or never ran. The trace audit's `retry.json` is not revalidated or cleared by the coverage gate.
- Risk: The run can finish as complete after a failed audit-triggered retry, leaving the very shallow blocked attempt that the independent audit required the agent to correct. A passing coverage count is not proof that the audit remediation succeeded.
- Direction: Capture and validate the audit-retry command result. After a triggered audit, require both (a) the retry operation to complete successfully and (b) a post-retry audit or explicit per-row reconciliation proving no unresolved thin/fabricated verdict remains. Keep ordinary coverage as a separate invariant.
- Non-goals: Do not automatically start a second audit retry round; the existing one-round limit remains. Do not treat an OpenCode command transport failure as an application-level blocker.
- Acceptance: Test a triggered audit with a retry command returning non-zero while the original blocked row still has otherwise valid coverage evidence; the scheduled run must remain incomplete. Test a successful retry that resolves the thin verdict and a successful retry that leaves unresolved thin rows; the latter must also remain incomplete without starting another round.

### JH-046 — Trace audit counts manual-review candidates as matched vacancies

- Status: Confirmed on current main.
- Evidence: `.opencode/skills/job-discovery/references/daily-report-format.md` §7 defines `Needs manual review` rows as unresolved candidates that are not matches and are never saved. In `.opencode/scripts/audit-run-trace.py`, `read_report()` skips only headings matching `排除|excluded|受阻|blocked|需要你回答|notes|说明`; it does not exclude `Needs manual review` or its localized equivalent. Because review rows use the same table format, numeric rows from that section are added to `rows`. The script then uses `len(rows)` as `matched` and as the denominator basis for `abandonRatio` (lines 380–383), even though these rows are not matched vacancies.
- Risk: Unresolved review candidates inflate the audit population and dilute the blocked/abandon ratio. On runs with one or two thin blocked attempts, this can suppress the ratio-based audit trigger and prevent the scheduler from running the corrective retry round.
- Direction: Use the same explicit in-scope section allowlist as the coverage gate. Include only confirmed matched source sections and the global Submitted section; exclude Needs manual review, Excluded and other non-application queues. Keep localized headings mapped to stable section identifiers.
- Non-goals: Do not change the trigger thresholds as part of this fix; first correct the denominator population.
- Acceptance: Add reports containing identical matched and blocked rows with and without additional Needs manual review rows. The audit's matched count, blocked count and abandonRatio must remain unchanged when review-only rows are added. Repeat with the localized section heading.


### JH-047 — Withdrawn: platform-wide halt is not the intended cross-platform behavior

- Status: Withdrawn after user clarification; do not implement the original finding.
- Original observation: `.opencode/scripts/daily-run.sh` can continue into Indeed Discovery after a LinkedIn halt file is written. This was initially classified as a defect because the existing shared `STOP_RULE` says a primary-platform trust signal stops the entire run.
- Clarification: LinkedIn and Indeed are independent platforms. A LinkedIn CAPTCHA, unusual-activity warning, rate limit or forced re-login does not establish that Indeed is at risk. The user explicitly rejects stopping Indeed solely because LinkedIn encountered a trust signal.
- Correct behavior: Halt all remaining LinkedIn browser actions for the day, but allow the Indeed phase to run if Indeed has not independently triggered its own halt. An Indeed trust signal halts Indeed; it must not retroactively invalidate completed LinkedIn work. Third-party ATS blockers remain per-vacancy as separately specified.
- Required follow-up: Update the shared `STOP_RULE` and halt-file model to be platform-scoped (for example, separate platform-specific halt records or a platform field checked by each source lifecycle). Ensure the scheduler checks the relevant source's halt before that source's next browser action. Do not use one platform's halt as a global run stop.
- Acceptance: (1) LinkedIn halt during LinkedIn Discovery prevents LinkedIn Apply but Indeed Discovery/Apply still run if Indeed is clear; (2) LinkedIn halt during LinkedIn Apply stops further LinkedIn work but does not suppress Indeed; (3) an Indeed halt prevents further Indeed actions; (4) a clear platform remains runnable when the other platform is halted.
- This is a policy correction, not a confirmed runtime defect.


### JH-048 — Skipped source phases still execute the source lifecycle

- Status: Confirmed on current main. Fix PR: [#31](https://github.com/aoda-zhang/Job-hunter/pull/31) guards the complete source lifecycle and includes the platform-isolation fix; its macOS fixture remains pending.
- Evidence:
  - `.opencode/scripts/apply-schedule.sh` creates separate LinkedIn and Indeed launchd jobs, setting `JOB_HUNTER_PHASES=linkedin` or `indeed`.
  - In `.opencode/scripts/daily-run.sh`, `run_phase()` returns success when a source is not selected, but the caller does not guard the rest of that source lifecycle.
  - For an Indeed-only invocation, the skipped LinkedIn lifecycle still searches for a report, finds none, and sets `linkedin_code=1`; the final scheduler exit is therefore a false failure even if Indeed succeeds.
  - For a LinkedIn-only invocation, the skipped Indeed lifecycle still calls `run_folder()`. That helper can return the LinkedIn run folder; the wrapper then interprets its matched count as Indeed's and may launch the Indeed Apply prompt against the LinkedIn report. The prompt's source restriction is not a code-level guard and does not make this lifecycle safe.
- Risk: Indeed-only runs can be falsely reported as failed. More seriously, LinkedIn-only runs can enter an unintended Indeed Apply session using another platform's report, creating cross-source processing risk.
- Direction: Skip the entire source lifecycle (report resolution, discovery post-processing, apply, audit, coverage, continuation, publish and desktop copy) when that source is not in `JOB_HUNTER_PHASES`. A skipped phase must not reuse another source's run folder or trigger any browser session.
- Non-goals: Do not change the separate LinkedIn and Indeed launchd jobs, their schedules, or the source-specific Discovery → Apply order.
- Acceptance: (1) With `JOB_HUNTER_PHASES=indeed`, LinkedIn is skipped without report lookup or Apply; Indeed runs and the final exit reflects only Indeed. (2) With `JOB_HUNTER_PHASES=linkedin`, Indeed is skipped without reusing the LinkedIn folder or starting Indeed Apply. (3) With both sources enabled, both lifecycles run normally. (4) Tests assert no OpenCode Apply session is launched for a skipped source.


### JH-049 — A global daily halt file suppresses the independent platform's Apply phase

- Status: Confirmed on current main. Fix PR: [#31](https://github.com/aoda-zhang/Job-hunter/pull/31) carries the platform-specific halt files and source-local stop behavior; local macOS scheduler validation remains outstanding.
- Evidence:
  - `.opencode/scripts/daily-run.sh` uses one shared path, `reports/runs/apply-halt-$RUN_DAY.json`, for both LinkedIn and Indeed.
  - After LinkedIn Discovery / Apply, the wrapper checks that shared file. If present, it skips LinkedIn Apply/post-processing.
  - The wrapper then still starts Indeed Discovery. Only after Indeed Discovery has already run does it check the same shared halt file; if present, it skips Indeed Apply and marks no platform-specific distinction.
  - Both checks occur after the corresponding Discovery call, so a halt recorded earlier that day does not prevent that platform's next scheduled Discovery from opening the browser; the source needs a halt check before every browser phase.
  - The injected `STOP_RULE` in `daily-run.sh`, the primary `.opencode/agents/job-hunter.md` agent, the canonical Job Discovery / Job Apply skills, both `.opencode/skills/job-discovery/references/{linkedin,indeed}.md` files, and all four README variants (`README.md`, `README.en.md`, `README.de.md`, `README.zh-CN.md`) describe a primary-platform signal as stopping the entire run / all applications. The Job Apply rule also says never switch to the other platform.
- Risk: A LinkedIn-only trust signal can suppress an otherwise-safe Indeed Apply phase after Indeed Discovery has already consumed time and created a report. The reverse direction is also unsafe if the shared file is used for an Indeed-originated halt. This is cross-platform coupling, not a justified safety control.
- Required behavior: Halt only the platform that emitted the primary-platform trust signal. A LinkedIn halt must prevent further LinkedIn navigation / Discovery / Apply / retry for the rest of the day, while a clear Indeed phase may proceed. An Indeed halt must not suppress LinkedIn. Third-party ATS signals remain per-vacancy blockers.
- Direction: Replace the shared all-platform halt state with platform-scoped halt records (`apply-halt-linkedin-YYYY-MM-DD.json` and `apply-halt-indeed-YYYY-MM-DD.json`). PR #31 implements the platform-specific rule and selected-source lifecycle checks. Update the injected `STOP_RULE`, the primary `job-hunter` agent, Discovery and Apply skills, LinkedIn / Indeed references and README variants consistently. Preserve exact signal text, URL, timestamp and manual-clear policy per platform.
- Acceptance: (1) LinkedIn halt during LinkedIn Discovery prevents LinkedIn Apply and later LinkedIn browser work but permits Indeed Discovery + Apply when Indeed is clear; (2) LinkedIn halt during LinkedIn Apply permits Indeed when clear; (3) Indeed halt prevents Indeed Apply / further Indeed browser work but does not suppress LinkedIn; (4) the primary agent, Discovery skill, Apply skill, both platform references, every README variant and scheduler prompt all express the same source-scoped rule; (5) no halt preserves current independent source order; (6) a halted source is not accidentally re-entered by coverage continuation, trace retry or later scheduled invocation that day.
- Relationship to JH-047: JH-047's original claim that continuing Indeed Discovery was a defect remains withdrawn. JH-049 records the actual defect: the shared halt incorrectly suppresses the other platform's Apply phase and the canonical policy says to stop both.


### JH-050 — Lifetime application-history deduplication is intentionally not used

- Status: Reviewed with the user; the existing rolling audit-based deduplication policy is intentional, not an implementation defect.
- Existing behavior: Across runs, Discovery checks the previous run's `job-audit.md` according to the existing `previousRunOnly` rule. It does not scan older run audits or introduce a lifetime Submitted-history lookup.
- Documentation note: The README variants describe `common.dedupe.skipApplied` with phrases such as “never apply to a vacancy twice” / “永不重复投递” without explicitly limiting that rule to same-run cross-platform duplicate suppression. This must not be interpreted as lifetime deduplication.
- Additional confirmed drift: `README.de.md` §7 says the index sets `appliedOn` and that every later run skips that vacancy. The current tracked workflow has no lifetime application index; cross-run dedupe is limited to the previous job-search run's `job-audit.md`, as the user explicitly confirmed.
- User-confirmed workflow: Keep the next run's cross-run deduplication limited to the existing job-audit check. The user will inspect unfinished or previously missed applications and handle any catch-up manually; the scheduler must not add an expanded application-history lookup or automatic reapplication logic.
- Direction: Preserve the current previous-run `job-audit.md` dedupe policy. Clarify in every README variant that `skipApplied` prevents a duplicate application on the other platform within the current run; across runs, only the previous job-search run's `job-audit.md` is consulted. Do not add a durable lifetime application-history store or change the rolling dedupe window as part of this audit.
- Non-goals: Do not read older application logs to create a new cross-run dedupe source; do not turn Blocked, Failed, Skipped or Inspected outcomes into permanent skips; do not automatically resume or resubmit prior vacancies. Existing same-run / same-day checks remain unchanged.
- Acceptance / preservation check: A subsequent run uses the previous run's `job-audit.md` under the current policy and does not consult older run audits or a newly introduced lifetime Submitted-history store. README wording clearly distinguishes same-run cross-platform suppression from cross-run previous-audit dedupe. Manual catch-up remains under user control.

### JH-051 — Scheduler phase and platform-halt isolation lack regression tests

- Status: Confirmed test-coverage gap on current main. PR #31 adds `test-daily-run-platform-isolation.sh` for selected-source and both platform-halt directions, including persisted same-day halt files; macOS zsh execution remains pending.
- Evidence: `.opencode/scripts` contains only one merged test script, `test-coverage-guard.sh`, with 16 `run_case` scenarios; the new scheduler fixture is still in an open Draft PR. Those scenarios exercise apply-coverage evidence (unstarted rows, excuses, login blockers, no-form scans, missing attempts, Submitted evidence, and read-only inspection). There are no test scripts or scenarios for `daily-run.sh` source-phase isolation or platform-scoped halt behavior.
- Risk: The cross-platform halt coupling (JH-049) and skipped-source lifecycle defect (JH-048) can regress without deterministic tests. Existing coverage tests do not execute or assert either behavior.
- Direction: Add focused scheduler tests using stubbed `opencode` / browser phases and isolated temporary report directories. Separately add previous-run `job-audit.md` integrity fixtures for JH-063; these must validate the existing rolling previous-run policy, not introduce lifetime Submitted-history lookup or automatic interrupted-run recovery. Keep scheduler and coverage-gate tests separate where practical.
- Acceptance: A local test command proves LinkedIn and Indeed halt isolation in both directions, including a halt file already present from an earlier same-day run; an unselected source launches no Discovery, Apply, coverage, retry or publish lifecycle; the selected source's exit status is independent; previous-run audit fixtures reject incomplete merged lists and accept valid complete audits under the existing previous-run-only policy. Existing Blocked/Failed retryability remains governed by the current application rules.
- Non-goals: Do not add tests asserting lifetime Submitted deduplication across arbitrary intervening runs; do not add a durable application-history store or automatic Apply recovery; do not treat test absence alone as proof of another runtime defect; do not claim tests pass until actually run in the repository environment.


### JH-052 — Continuation skips temporary Blocked outcomes that still require bot-check retries

- Status: Confirmed contradiction across current main Skill and scheduler prompts.
- Evidence:
  - `.opencode/skills/job-apply/SKILL.md` §4d step 1 requires a third-party bot-check to be recorded as `blocked (pending retry)` in `fields.json` and the applications log with `pending retry 0/2`.
  - §4d steps 2–4 require retrying those vacancies (up to two retries) before moving to the next language group, and recording a final blocked outcome only after both retries fail.
  - §1 step 5 says to skip any vacancy with `applyStatus` in `submitted`, `blocked` or `failed` unless the user explicitly asks to retry; it does not exempt `blocked (pending retry)`.
  - `.opencode/scripts/daily-run.sh` `continue_apply_phase()` prompt explicitly says: “Do not ... touch jobs already Submitted or Blocked.” It does not distinguish temporary pending-retry blockers from final blockers.
  - The injected `STOP_RULE` also instructs the agent to defer third-party bot-checks and retry them in the same pass, but does not add an explicit continuation exception.
  - `.opencode/scripts/check-apply-coverage.sh` treats a `Blocked` report row as attempted when it has a matching Blocked/Failed log or fields outcome plus an `attempts[]` trail; it does not inspect a `pending retry` marker or retry count. Thus a pending bot-check can satisfy the coverage gate, so the scheduler may finish without invoking continuation at all when no other vacancy is unattempted.
- Failure scenario: An Apply phase exits after recording a third-party bot-check as Blocked pending retry but before completing the retry queue. The coverage gate can count that row as attempted because it validates the Blocked evidence and attempt trail but not the pending retry state. If other rows are covered, the scheduler sees a passing gate and ends; if other rows remain uncovered, continuation explicitly says not to touch Blocked rows. In either path the required retries can be omitted.
- Risk: Temporary blockers can silently become terminal after interruption, violating the explicit two-retry policy and producing an inaccurate final outcome.
- Direction: Represent retry state explicitly and consistently (for example, `applyStatus: blocked` plus `retryState: pending`, `retryCount`, and original signal), or use a distinct nonterminal status. Ensure the continuation queue includes pending retries before new language-group work; only final Blocked outcomes are excluded. Keep the retry limit and chronology durable across process restarts.
- Acceptance: (1) A pending bot-check is retried after an interrupted first pass; (2) continuation never skips `pending retry` entries; (3) final Blocked after two failed retries is not retried again automatically; (4) successful retry transitions to Submitted with verification evidence and no stale blocked marker; (5) a primary-platform halt is never treated as a third-party retry candidate.
- Non-goals: Do not retry final missing-answer, missing-document, expired-posting or policy blockers; do not override the platform-scoped halt requirement recorded in JH-047/JH-049.


### JH-053 — Legitimate no-open Skipped outcomes are required to carry an actual-attempt timestamp

- Status: Confirmed contradiction between current main Apply Skill schema and coverage-gate behavior.
- Evidence:
  - `.opencode/skills/job-apply/SKILL.md` §1 step 2 requires a duplicate already handled in the previous run to be marked `skipped: already applied` without opening a form or filling any field. §1 step 6 similarly skips a vacancy already applied on another platform.
  - §1 step 5 skips jobs with prior terminal statuses without opening the form; §6 also says a row skipped because another platform already had the application is never touched.
  - §6 defines `applyAttemptedAt` as the ISO date-time of an actual application attempt and makes it mandatory for `submitted`, `blocked`, `failed` and `skipped`. It also makes `attemptEvidence` mandatory for every `skipped` row.
  - `.opencode/scripts/check-apply-coverage.sh` explicitly recognizes duplicate-location rows as legitimately never opened and accepts a concrete `Skipped` applications-log row without requiring a `fields.json` attempt timestamp/trail. Its comment says such rows “are legitimately never opened”.
- Risk: The schema asks the agent to invent an actual-attempt timestamp for a deliberate no-open dedupe skip, or to omit a mandatory field and contradict the Skill. Different agents/runs may produce inconsistent evidence and reports.
- Direction: Separate decision-time metadata from attempt-time metadata. For a no-open policy/dedupe skip, use a field such as `applySkippedAt` (ISO timestamp) plus `applySkipReason` / matched prior application reference; do not set `applyAttemptedAt` or fabricate an `attempts[]` entry. Reserve `applyAttemptedAt` and concrete page evidence for vacancies actually opened/attempted. Keep a concrete `Skipped` application-log row as the durable report outcome.
- Acceptance: (1) Previously Submitted duplicate is skipped without opening a page and passes coverage with explicit prior-application evidence; (2) duplicate-location skip is accepted without a fabricated attempt timestamp; (3) a genuine ATS-based Skipped outcome still requires its own observed page evidence; (4) coverage rejects a no-open skip with no concrete reason or prior-vacancy reference; (5) timestamps clearly distinguish skip decision time from actual application attempt time.
- Non-goals: Do not weaken evidence for ATS-based Skipped outcomes after opening a vacancy; do not convert a prior Submitted outcome into a new application attempt.


### JH-054 — Needs-registration vacancies are excluded from the coverage gate

- Status: Confirmed coverage omission for a documented matched-vacancy section.
- Evidence:
  - `.opencode/skills/job-discovery/references/daily-report-format.md` §6b says `Needs registration / login` contains vacancies whose only remaining obstacle is a portal account; these rows still carry `applyStatus: blocked` and full evidence in their `fields.json`. It is a user work list, not a different outcome.
  - The same report format says every matched vacancy with an apply control gets a per-vacancy folder, but `jd.txt` is saved only when a cover letter is needed or a form exposes a cover-letter field.
  - `.opencode/scripts/check-apply-coverage.sh` includes `needs registration` in `SKIP_SECTION`, so rows in that section are not added to `report_rows`.
  - Its fallback scan counts unclaimed folders only when they contain `jd.txt`; therefore a Needs registration row with no required JD archive is neither a report row nor an extra-folder candidate.
- Risk: A matched vacancy blocked by registration/login can disappear from coverage accounting when no `jd.txt` is required. The gate may report full coverage even though this matched vacancy was not evaluated by the gate.
- Direction: Do not exclude `Needs registration / login` from coverage. Parse its rows using the same vacancy identity and evidence rules as other matched rows, or explicitly include that section in a shared in-scope section allowlist. Keep `Needs manual review` excluded because it is not a match. Do not make `jd.txt` presence a prerequisite for counting a matched vacancy.
- Acceptance: (1) A Needs registration row with a matching concrete Blocked outcome is counted; (2) the same row without a valid log/fields outcome fails coverage; (3) the result is the same with and without `jd.txt`; (4) Needs manual review remains out of matched coverage; (5) a Submitted row remains counted once in the global Submitted section.
- Non-goals: Do not change the business classification of registration/login blockers; do not treat Needs manual review as matched.


### JH-055 — Distinct vacancies can collide in per-vacancy folder identity

- Status: Confirmed identity-model conflict between report deduplication and per-vacancy artifact storage.
- Evidence:
  - `.opencode/skills/job-discovery/references/daily-report-format.md` §1 says report rows are deduplicated by canonical URL; when absent, fallback identity is `source + company + title + location`. Thus two same-company/same-title vacancies with distinct canonical URLs can remain distinct rows.
  - The same §1 requires per-vacancy artifacts under `<Company>-<JobTitle>/`, explicitly drops gender markers, and prohibits IDs or dates in folder names. No collision-resolution suffix or canonical-ID manifest is specified.
  - `.opencode/scripts/check-apply-coverage.sh` loads folders into a dictionary keyed by folder name, then `folder_for(company, title)` collects matching folders but returns `exact[0]` whenever any exact candidates exist. It does not compare the report row URL/job ID with folder metadata before choosing the first candidate.
  - `.opencode/scripts/audit-run-trace.py` independently locates a vacancy folder using only company-name and title-word overlap. Although it extracts a job ID from the report URL for trace-event matching, `locate_fields()` does not use that ID or the canonical URL when selecting `fields.json`; a same-company/same-title sibling can therefore lend its attempt and verification evidence to the wrong trace verdict.
  - `daily-report-format.md` §1 also prohibits candidate-independent identity fields such as jobId, company name or published title in `fields.json`, saying the folder name identifies the vacancy. That leaves no authoritative per-folder canonical identity to disambiguate collisions.
- Risk: Two distinct report rows can write into the same folder or have their coverage evidence mapped to the wrong vacancy. One vacancy's form fields, JD, cover letter or Submitted evidence may be reused for another vacancy, and the gate may count the wrong outcome.
- Direction: Keep a human-readable company/title folder prefix but add a deterministic collision-safe identity suffix derived from the canonical job ID or canonical URL. Store a minimal immutable vacancy identity manifest (canonical URL/job ID, company, published title, source/location) in each folder; do not put candidate personal data there. Make `folder_for` require an exact identity match and fail closed on ambiguity rather than selecting `exact[0]`. Preserve legacy folder compatibility only when exactly one unambiguous candidate exists.
- Acceptance: (1) Two same-company/same-title rows with different canonical URLs receive separate folders; (2) their `fields.json`, JD and cover letters remain isolated; (3) Coverage Gate maps each report row only to the matching canonical identity; (4) ambiguous or missing identity fails closed; (5) same vacancy repeated across sources follows the configured cross-source dedupe policy and does not create a second application folder.
- Non-goals: Do not change the business rule that one canonical vacancy should be applied once; do not weaken canonical-URL deduplication to company/title-only matching.


### JH-056 — Cover-letter validation does not bind the saved JD to the exact vacancy

- Status: Confirmed validation gap; the workflow's manual identity requirement is not represented by the JSON schema or automated gates.
- Evidence:
  - `.opencode/skills/job-apply/SKILL.md` §4 requires the current vacancy's `cover-letter.json`, `jd.txt` and PDF to identify the same company, published role and canonical job URL/job ID as the application.
  - `.opencode/skills/cover-letter/references/fields.md` defines the JSON fields and example, including company, role, `jd_file` and JD-derived content, but no canonical job URL or job ID identity field.
  - `.opencode/skills/cover-letter/scripts/check_letter.py` requires company, role and content fields but does not require or validate a canonical URL/job ID, nor verify that the saved JD belongs to the named company/role.
  - `.opencode/skills/cover-letter/scripts/alignment.py` loads the adjacent `jd.txt` and checks that `jd_requirements` and `core_tech` occur in its text and that P3 shares vocabulary. It does not compare the JD's employer, published role or canonical URL/job ID with the JSON/application identity. A different JD with overlapping requirements can pass these relevance checks.
  - `render.py` renders the JSON's company and role but does not establish a binding between the letter and the source vacancy URL/job ID.
- Risk: A stale or misfiled JD/letter from another vacancy can pass the current content-alignment checks and be uploaded to the wrong application, particularly when role titles or requirements overlap. The manual instruction to compare identities has no structured source of truth to compare against and no automated enforcement.
- Direction: Add a minimal vacancy identity block to the letter JSON (canonical job URL and/or stable job ID, plus source/company/published role as needed); populate it from the current report row. Validate it against the current report row and the vacancy folder manifest before rendering/upload. Preserve the source URL/job ID alongside the archived JD or in a small immutable manifest; fail closed when identity is missing or mismatched. Do not infer identity from text overlap alone.
- Acceptance: (1) Letter JSON identity matches the current report row's canonical URL/job ID; (2) archived JD identity is explicitly tied to the same vacancy; (3) a different vacancy's JD with overlapping keywords fails; (4) changing only the JD file to another posting fails before upload; (5) same-vacancy JD reuse for duplicate city postings is allowed only when canonical vacancy identity is confirmed; (6) legacy artifacts without identity are handled explicitly and never silently treated as verified.
- Non-goals: Do not change P1/P2/P3 content rules or the JD relevance algorithm except where necessary to enforce vacancy identity.

### JH-057 — Cross-source duplicate rows have no reliable apply exclusion

- Status: Confirmed instruction-level conflict and Apply-queue exposure; an end-to-end duplicate-submission reproduction remains a regression-test requirement.
- Evidence:
  - `.opencode/skills/job-discovery/SKILL.md` §2 says that with `crossSource: true`, the same `company + title + city` on two platforms is one vacancy: keep the first row and annotate the second.
  - `references/step-2-merge-filter.md` §1 instead says cross-source duplicates are annotated, never merged, while §6 sends every surviving row to JD review.
  - `references/job-index-and-audit.md` §1 says an unapplied cross-source hit stays eligible and both rows are kept only when they are genuinely different postings. The instructions do not define a deterministic test for that distinction.
  - `.opencode/skills/job-apply/SKILL.md` §1 says to take every row in the matched tables and attempt every eligible matched vacancy. Its pre-apply dedupe checks the previous run and application log, but does not define a same-run exclusion for a second row annotated as the same cross-source vacancy.
  - `.opencode/skills/job-apply/SKILL.md` §1 explicitly builds the queue from every matched row and says every eligible JD is attempted; its same-day cross-platform skip applies only when the application log already records an application from another platform. It does not exclude an unapplied mirrored row.
- Risk: The written policy is internally inconsistent, and the Apply queue has no same-run duplicate exclusion for an unapplied mirrored row. A LinkedIn/Indeed copy can therefore be reviewed and attempted twice, risking duplicate applications. The precise runtime path still needs a regression fixture.
- Direction: Define one authoritative cross-source identity decision. If two rows represent the same vacancy, retain one canonical application row and mark the other as a non-applicable duplicate; if they are genuinely distinct postings, require evidence such as distinct stable job IDs / canonical posting identities. Enforce the decision in both report generation and Apply queue construction, not only in Notes.
- Acceptance: (1) Same vacancy across LinkedIn and Indeed with different URLs but matching stable identity produces one application candidate; (2) genuinely distinct postings remain independently eligible; (3) a duplicate marker cannot enter the Apply queue; (4) counts and audit records distinguish duplicate cards from distinct vacancies; (5) a two-source regression fixture proves no duplicate submission.
- Non-goals: Do not change the user's approved platform-isolated halt behavior; do not merge genuinely distinct postings merely because company, title and city match.

### JH-058 — Multi-city vacancy deduplication rules contradict each other

- Status: Confirmed instruction-level conflict; exact runtime handling depends on which reference the Discovery / Apply agent follows.
- Evidence:
  - `.opencode/skills/job-discovery/SKILL.md` §2 defines one location per company + role: keep the preferred city and do not list, open or apply to the other city rows.
  - `.opencode/skills/job-discovery/references/step-2-merge-filter.md` §1 says a same-platform duplicate with a different job ID, including a multi-city posting, is only flagged as `⚠️ possible duplicate`; it does not instruct the workflow to remove that row from JD review.
  - `.opencode/skills/job-discovery/references/job-index-and-audit.md` §1 says soft dedup must keep different cities separate, explicitly says “Never merge different cities”, and says duplicate annotations never delete or reclassify rows.
  - `.opencode/skills/cover-letter/SKILL.md` repeats the one-location policy and requires other-city letters to carry `duplicate_of`, while Apply only skips a vacancy when its letter JSON has that marker. This is not reconciled with the Discovery instruction that the duplicate row should never be listed or opened.
- Risk: The same vacancy can be reviewed and applied to in multiple cities if the soft-dedup path is followed, or a genuinely distinct vacancy can be suppressed if the one-location rule is applied using company/title alone. The current instructions do not define how stable posting identity distinguishes those cases.
- Direction: Establish one authoritative rule: first determine whether the city variants share the same canonical vacancy identity / employer posting; if they are the same vacancy, retain the configured preferred location and mark all others as non-applicable duplicates before JD review and Apply queue construction. If stable identities prove they are distinct vacancies, retain both. Align Discovery, audit, cover-letter and Apply rules to that decision; do not use company/title alone to collapse distinct postings.
- Acceptance: (1) Same canonical vacancy across multiple cities yields one eligible application row; (2) non-preferred city rows remain in the audit with an explicit duplicate reference but never enter JD review or Apply; (3) distinct canonical vacancy IDs remain independently eligible even when company/title match; (4) report counts and application logs reflect the canonical-vacancy decision; (5) regression fixtures cover same-ID multi-city and different-ID same-title cases.
- Non-goals: Do not change the preferred-city ordering unless separately requested; do not collapse genuinely distinct vacancies solely because company and title match.

### JH-059 — Daily-run lock acquisition is not atomic

- Status: Conditional race condition by static control-flow inspection; not a current-workflow defect under the user's confirmed sequential operating schedule.
- Evidence:
  - `.opencode/scripts/daily-run.sh` lines 41–53 implement the advertised single-instance lock by checking whether `.daily-run.lock` exists, reading and probing its PID, then writing the current PID.
  - The existence check and PID write are separate filesystem operations; there is no atomic lock primitive such as `mkdir`, `flock` or an exclusive-create operation around acquisition.
  - `.opencode/scripts/apply-schedule.sh` creates separate launchd jobs for LinkedIn and Indeed, both invoking `daily-run.sh`. Their schedules can overlap or fire close together, so both processes can observe no lock before either writes it.
  - The Feed runner's separate lock usage is covered by the complete deletion scope in JH-067; it is not part of the retained job-search lock design.
  - The EXIT trap removes the shared lock path unconditionally. If competing processes pass the race, one process can remove the lock while another is still active, allowing a third process to start.
- Risk: If two runs are started concurrently, they could control the same Chrome session and race on shared state. The user has confirmed that LinkedIn and Indeed are not run concurrently, so this is not a reason to redesign the local scheduler now.
- Direction: Keep the current simple single-run guard. Revisit atomic ownership only if the actual operating schedule changes or a real overlap is observed. JH-065 separately records the expected refusal when two source schedules actually overlap; that is an operational safeguard, not a second lock defect.
- Acceptance: No concurrency implementation or concurrency regression test is required under the user's confirmed sequential operating schedule. Retain the existing simple guard; revisit atomic ownership only if the operating schedule changes or a real overlapping invocation is observed.
- Non-goals: Do not serialize LinkedIn and Indeed sequentially within a single run; do not change platform-scoped trust halts; this lock only prevents concurrent browser sessions.

### JH-060 — Collision-suffixed run folders are not passed to Apply

- Status: Confirmed path-contract mismatch between Discovery and the scheduler; runtime reproduction remains a regression-test requirement.
- Evidence:
  - `.opencode/skills/job-discovery/SKILL.md` defines one report directory per run and explicitly allows `-2` / `-3` suffixes when the minute-based `YYYY-MM-DD-HHMM` path collides.
  - `.opencode/scripts/daily-run.sh` sets `JOB_HUNTER_RUN_STAMP` to minute precision and both LinkedIn / Indeed Discovery prompts instruct the agent to write to the unsuffixed `reports/daily/$RUN_DAY/$RUN_STAMP/report.md`.
  - Both Apply prompts also hardcode that unsuffixed path when reading the report; they do not receive or resolve the actual collision-suffixed folder.
  - The wrapper's `run_folder()` independently searches `$RUN_STAMP*` and selects the lexicographically last folder. Thus wrapper-side coverage / publishing may target a suffixed folder while the model's Apply prompt reads the base folder, potentially a different run's report.
- Risk: When two sequential runs start within the same minute and the later Discovery correctly creates a `-2` folder, its Apply phase can read the earlier run's unsuffixed report. The wrapper can then run coverage, publish and copy a different folder from the one the Apply agent processed.
- Direction: Resolve the actual run folder once, create it atomically with collision-safe naming, and pass that exact path to Discovery, Apply, coverage, publishing and desktop-copy operations. Do not independently rediscover the folder using a wildcard or lexicographic ordering. Persist the resolved path as the run identity for the whole process.
- Acceptance: (1) Two sequential runs with the same minute stamp receive distinct folders; (2) each Apply prompt reads its own Discovery report; (3) coverage, trace audit, publish and desktop copy use the same resolved folder; (4) an existing base folder and `-2` folder cannot be mistaken for the current run; (5) a regression test exercises collision handling end-to-end.
- Non-goals: Do not change the report's human-readable timestamp format; do not merge separate runs or change source-specific phase order.

### JH-061 — Indeed Discovery transport recovery does not clear a recovered phase failure

- Status: Confirmed control-flow asymmetry. Fix PR: [#33](https://github.com/aoda-zhang/Job-hunter/pull/33) applies complete-report recovery symmetrically to LinkedIn and Indeed; scheduler fixture execution remains pending.
- Evidence:
  - `.opencode/scripts/daily-run.sh` documents that a CLI transport error can terminate the foreground client while the server-side OpenCode session continues and finishes writing the report.
  - In the LinkedIn lifecycle, after `wait_for_report` finds a complete report, lines 376–379 explicitly reset a non-zero Discovery CLI exit to success and continue with Apply.
  - In the Indeed lifecycle, the same report wait and Apply path exists, but there is no equivalent reset when the report is complete and `indeed_code` is non-zero.
  - The final exit condition returns failure whenever either source code remains non-zero, even if Indeed Apply and its Coverage Gate complete successfully.
- Risk: An Indeed run can complete Discovery, Apply and coverage successfully after a recoverable CLI transport interruption, yet the scheduler reports the whole run as failed. This creates false failure alerts and can trigger unnecessary reruns or manual investigation.
- Direction: Apply the same explicit recovery rule to both source lifecycles: only clear the CLI error when the expected report passes the full completion check; preserve failure when the report is absent or incomplete. Prefer extracting the shared discovery-wait/recovery logic to prevent future source drift.
- Acceptance: (1) LinkedIn and Indeed both recover when the CLI exits non-zero but their own report is complete; (2) both remain failed when the report is missing or incomplete; (3) Apply and Coverage Gate still run only after report completion; (4) final exit status reflects actual phase / coverage outcome rather than a recovered transport error; (5) regression tests cover both sources symmetrically.
- Non-goals: Do not suppress genuine Discovery, Apply or Coverage Gate failures; do not alter platform-scoped halt behavior.

### JH-062 — An incomplete report file can be treated as a successful zero-match Discovery

- Status: Confirmed scheduler control-flow defect. Fix PR: [#33](https://github.com/aoda-zhang/Job-hunter/pull/33) requires `report_ready` before treating a report as usable and adds missing / partial / zero-match fixtures; macOS scheduler execution remains pending.
- Evidence:
  - `.opencode/scripts/daily-run.sh` defines `report_ready()` to require a report summary row matching `Matched / Matches / 匹配` and a numeric count.
  - Both source lifecycles call `wait_for_report "$folder" ... || true`, explicitly discard the readiness timeout/failure.
  - After waiting, each lifecycle checks only whether `$folder/report.md` exists. It does not require `report_ready "$folder"` to succeed before proceeding.
  - `report_matched()` prints `0` when the report is missing the summary row. If a partial report file exists, the lifecycle therefore takes the zero-match branch, skips Apply and never runs the coverage gate for those rows.
  - Helper-level fixture using the exact embedded parsing expressions: a partial existing report produced `report_ready=false` and `report_matched=0`; an explicit `| Matched | 0 |` report produced `report_ready=true` and `report_matched=0`. The caller's ignored wait result and file-exists-only branch remain confirmed by source inspection.
  - The final exit status only checks `linkedin_code` and `indeed_code`; this incomplete-report path does not set either code non-zero.
- Risk: Discovery can write or leave behind a partial `report.md` and then stall or fail before the summary is written. The scheduler may interpret it as a valid zero-match result, skip all applications and coverage checks, and exit successfully. This silently loses matched vacancies and produces a false-success run.
- Direction: Treat report readiness as a hard phase postcondition. After `wait_for_report`, require `report_ready "$folder"`; if readiness times out or the completion marker is absent, mark that source incomplete and set its exit code non-zero. Never interpret an absent / malformed summary as zero matches. Consider validating the mandatory run header, summary and required audit artifact before Apply.
- Acceptance: (1) Missing report fails the source phase; (2) partial report file without the completion summary fails and never starts Apply; (3) a valid report with an explicit matched count of zero is accepted as zero matches; (4) a valid positive-match report proceeds to Apply and Coverage Gate; (5) both LinkedIn and Indeed behave identically; (6) regression tests prove the overall scheduler exits non-zero for partial reports.
- Non-goals: Do not change the Discovery transport-recovery behavior when a complete report is eventually written; do not classify a valid zero-match report as a failure.


### JH-063 — Incomplete job-audit files can become authoritative previous-run dedupe data

- Status: Confirmed integrity-validation gap. Fix PR [#34](https://github.com/aoda-zhang/Job-hunter/pull/34) adds a run-bound completion marker, count / table validator, current-run readiness gate and previous-run validation policy, with unit fixtures. Review found one missing invariant: the sum of per-title `New after dedupe` must equal `unique`; this is under review. End-to-end proof that omitted keys from a partial audit are not rediscovered remains open; macOS scheduler execution is pending.
- Evidence:
  - `.opencode/skills/job-discovery/SKILL.md` makes the previous-run set depend on every key in the most recent job-search run's job-audit.md merged list. It falls back to report.md only when the audit file is missing or has no merged list.
  - `references/daily-report-format.md` calls job-audit.md mandatory and describes it as the complete evidence trail for every merged card, but does not define a completion marker, integrity check or recovery behavior for a truncated / partial merged list.
  - `.opencode/scripts/daily-run.sh` considers Discovery ready solely when report.md contains a numeric Matched / Matches / 匹配 summary row. It does not verify that the corresponding job-audit.md exists, contains both required tables, has a valid counts line, or is complete before Apply / later run processing.
  - Step 1 writes the per-title table, merged list and counts line; step 2 and step 3 then update the merged-list statuses. No machine-enforced check binds the final report to a complete audit artifact.
- Risk: If a run leaves a partial job-audit.md that already contains a merged-list header, the next run treats that partial list as authoritative and does not use the report fallback. Vacancies omitted from the partial list—including rows that were reviewed, excluded or shallow-filtered—can be rediscovered and reprocessed. The fallback cannot be relied on to repair a present-but-incomplete audit.
- Direction: Give each audit artifact an explicit completion contract (final run-bound marker plus validated per-title / merged counts) and make current-run readiness require a valid completed audit. Validate the previous-run artifact before dedupe. Missing / legacy audits may fall back only when `report.md` contains the complete dedupe set; the current summary-only format does not, so fail closed. If validation fails, mark the current source incomplete and never consume a partial audit as the previous-run set.
- Acceptance: (1) Missing audit follows the documented fallback only if that fallback is complete enough for the defined dedupe contract; (2) empty audits and header-only merged lists with non-zero card / unique counts are rejected; (3) a merged list missing its completion marker or whose counts do not reconcile is rejected; (4) a valid zero-card audit is accepted; (5) a valid complete audit is used for previous-run dedupe; (6) a regression test proves omitted keys from a partial audit are not rediscovered as new jobs.
- Non-goals: Do not change the single-most-recent-run dedupe window, application-log semantics, or the rule that all statuses in a completed merged list are included.


### JH-064 — Combined source phases have conflicting ownership of one run report

- Status: Conditional scheduler / Discovery contract mismatch; relevant only when both sources are run in one `daily-run.sh` invocation. The normal launchd configuration creates separate source-specific invocations.
- Evidence:
  - `.opencode/scripts/daily-run.sh` creates one `RUN_STAMP` before either source phase and exports it for the whole invocation. With the default `JOB_HUNTER_PHASES=linkedin,indeed`, both source Discovery sessions receive the same run day and stamp.
  - The LinkedIn and Indeed Discovery prompts each instruct their isolated session to create the run's `report.md` at that identical path, while each prompt also restricts its own session to one source and tells it not to merge with another run.
  - The wrapper runs LinkedIn Discovery and LinkedIn Apply before it starts Indeed Discovery and Indeed Apply. Thus the Indeed Discovery session is started after the LinkedIn Apply session has already read and updated the shared report path.
  - `daily-report-format.md` defines one report per run, with one matched section per source in configured source order, and says the same run keeps one folder. It does not define how a second isolated source Discovery session must merge its results into an already populated report and `job-audit.md` without losing prior-source content or outcomes.
  - The Discovery Skill also says step 1 must finish every source before step 2 starts, which the combined wrapper's source-by-source Discovery → Apply → next-source Discovery sequence does not follow.
- Risk: A manual combined-source invocation may leave report ownership ambiguous. The user's normal sequential source-specific schedule avoids this path, so it should not block fixes to the regular local Discovery / Apply flow.
- Direction: Define one authoritative lifecycle for combined runs. Ensure each report and audit artifact has a single writer or an explicit source-aware merge operation that preserves prior-source rows, statuses, notes, applications and ordering. Align the scheduler's phase order with the Discovery step contract, or explicitly revise the contract and report model. Keep separately scheduled single-source runs isolated.
- Acceptance: (1) A combined LinkedIn + Indeed run creates one unambiguous run identity; (2) both source sections and both source audit lists survive in the final artifacts; (3) LinkedIn Apply outcomes survive the subsequent Indeed Discovery update; (4) source order and per-source counts reconcile; (5) the final run audit and published / desktop copies point to the same complete report; (6) a two-source fixture detects overwrite, truncation, duplicate sections and stale counts.
- Non-goals: Do not merge separately scheduled LinkedIn-only and Indeed-only runs; do not change platform-scoped halt behavior; do not claim runtime data loss without reproducing it.


### JH-065 — Shared lock rejects overlapping source schedules (not applicable to the current operating schedule)

- Status: Confirmed conditional behavior; not a current-workflow defect under the user's stated schedule. Retain as an operational constraint, not an implementation priority.
- Evidence:
  - `.opencode/scripts/apply-schedule.sh` installs two independent launchd jobs: `ai.jobhunter.daily` with `JOB_HUNTER_PHASES=linkedin`, and `ai.jobhunter.indeed` with `JOB_HUNTER_PHASES=indeed`.
  - Each job has its own `StartCalendarInterval` configuration, and the schedule generator accepts the same time for both jobs; there is no validation requiring a gap between them.
  - Both jobs invoke the same `.opencode/scripts/daily-run.sh`, which uses the single shared `reports/runs/.daily-run.lock`.
  - When the lock holder PID is alive, the second invocation logs `start refused: daily run already active` and exits with code 3 before running any phase.
- Applicability: The user has clarified that LinkedIn and Indeed will not be run at the same time: Indeed is scheduled once on the weekend, while LinkedIn follows its own schedule. If the configured Indeed start time is outside an active LinkedIn run window, this lock behavior is not encountered. The actual configured times and run durations should be checked if the schedule changes; no assumption is made here that a weekend run can never overlap.
- Direction: No scheduler redesign or queue implementation is warranted for the current operating model. Keep the single-instance lock to protect the shared browser. Revisit only if the user later schedules overlapping runs or needs one source to queue behind another.
- Acceptance / operational check: Confirm the configured weekend Indeed time does not overlap a LinkedIn run; retain the lock-refusal log as a visible safeguard if an unexpected overlap occurs.
- Non-goals: Do not add a queue solely for this hypothetical case; do not remove the shared single-instance lock; do not permit concurrent browser sessions.


### JH-066 — Interrupted Apply work is handled manually by design

- Status: Reviewed with the user; intentional operating behavior, not an implementation defect.
- Existing behavior: The next Discovery run continues to use the previous run's `job-audit.md` as its previous-run dedupe source, following the existing rules. It does not resume or replay unfinished Apply work from an earlier run.
- User-confirmed workflow: The user checks an interrupted run's remaining applications and handles them manually or through a separate manual catch-up. The next scheduled run then proceeds normally; it does not add an automatic recovery phase.
- Direction: Preserve the existing run lifecycle and previous-run `job-audit.md` dedupe behavior. Do not add interrupted-run discovery, Apply queue replay, automatic retries, a durable cross-run application-state store, or an expanded history lookup as part of this finding.
- Non-goals: Do not change which prior-run audit entries are considered by the existing dedupe rules; do not use the applications log as a new cross-run recovery queue; do not automatically resubmit vacancies from an interrupted run.
- Acceptance / preservation check: A normal next run reads the previous run's `job-audit.md` using the existing logic, does not resume the earlier Apply queue, and does not alter source ordering or application scope. The user remains responsible for checking and manually catching up unfinished applications.

### JH-067 — Remove the optional LinkedIn Feed feature set

- Status: Superseded by an explicit user scope decision on 2026-12-12: remove all Feed Review and Feed Jobs functionality. The stale index lookup is no longer a standalone repair item.
- Evidence:
  - `.opencode/skills/job-discovery/references/job-index-and-audit.md` explicitly defines `reports/job-index.json` as legacy and says never to read or write it.
  - `.opencode/skills/job-discovery/SKILL.md` repeats that the legacy index is never read or written.
  - The optional feature set consists of `.opencode/scripts/feed-review-run.sh`, the `linkedin-feed-review` and `linkedin-feed-jobs` Skills and their reference directories, `platforms.LinkedIn.feedReview`, `platforms.LinkedIn.feedJobs`, `schedules.linkedinFeedReview`, the `ai.jobhunter.feedreview` launchd job, `reports/linkedin-feed/` outputs, and their README / agent / scheduler references.
  - Both feed feature flags are currently disabled by default, but the scripts, Skills, configuration, scheduling and documentation remain in the repository.
- User instruction: Remove the entire optional LinkedIn Feed feature set rather than fixing or maintaining it.
- Removal scope: Delete the feed runner script; both feed Skills and all feed-only references; feed configuration blocks and scheduler handling; the feed launchd label / plist and logs; feed report publishing / output handling; and all feed-specific README, agent, scheduler, lock and test references. Remove feed-only report directories or generated artifacts from the tracked project where present.
- Preserve: Normal LinkedIn job search, Indeed job search, their schedules, source-isolated trust halts, standard reports, and the user-approved previous-run `job-audit.md` dedupe behavior.
- Non-goals: Do not replace Feed Review / Feed Jobs with another feed feature; do not move feed posts into normal Discovery; do not change normal job-search dedupe or Apply behavior.
- Acceptance: No feed-only scripts, Skills, config keys, schedule entries, launchd artifacts, report outputs, publishing rules or documentation remain; normal LinkedIn / Indeed discovery, Apply and scheduling continue to work unchanged.

### JH-068 — Publisher pruning does not exclude private application logs

- Status: Confirmed cleanup-boundary gap; whether private logs already exist in the configured remote is not established. [PR #28](https://github.com/aoda-zhang/Job-hunter/pull/28) consolidates source rejection, private-path pruning and reserved-destination rejection (PR #25 was closed unmerged). PR #26 separately removes applicant `fields.json` from publication. Recheck the combined `report-publish.sh` diff before merging #26 and #28.
- Evidence:
  - `.opencode/skills/job-discovery/references/job-index-and-audit.md` and `.gitignore` define `reports/applications/` as local-only personal data that must never be published.
  - `.opencode/scripts/report-publish.sh` `prune_report_repo()` allows every file matching `*.md` under `reports/` and does not exclude the `reports/applications/` directory before applying that extension allowlist.
  - Consequently, an existing `reports/applications/YYYY-MM-DD.md` file in the report remote survives the next publish/prune cycle. The normal run-folder copy does not itself add the local application log, so a historical remote leak is not claimed.
- Risk: Application history already present in the remote can remain exposed indefinitely despite the documented local-only policy.
- Direction: Explicitly exclude and remove `reports/applications/` and `reports/runs/` before the artifact allowlist; reject private directories as publish sources and reject destinations equal to or beneath those reserved paths after path normalization. PR #25 addresses source rejection/pruning; PR #28 adds destination rejection. Keep normal job-search report artifacts unaffected; remove feed-only publication paths.
- Acceptance: Seed a test report remote with `reports/applications/YYYY-MM-DD.md` and `reports/runs/` data, publish an unrelated report, and verify private paths are removed and never staged while approved report artifacts remain.

### JH-069 — Desktop copy includes internal trace-audit artifacts

- Status: Confirmed copy-scope mismatch on current main.
- Evidence:
  - `.opencode/scripts/copy-report-to-desktop.sh` documents that only report artifacts are copied, but its recursive `**/*(.N)` loop copies every non-hidden file in the run folder without an artifact allowlist.
  - `.opencode/scripts/audit-run-trace.py` writes `audit/trace.json`, `audit/retry.json` and `audit/trace.txt` inside that same run folder.
  - `daily-run.sh` runs the trace audit after Apply and then invokes `copy_desktop_report`, so these non-hidden audit files are present when the Desktop copy runs.
- Risk: Desktop snapshots include internal trace/retry evidence that the copy script's documented artifact boundary says should remain out of the report snapshot.
- Direction: Apply an explicit report-artifact allowlist to Desktop copying, and exclude internal audit directories/files while preserving `report.md`, `job-audit.md` and intended per-vacancy deliverables.
- Acceptance: A fixture containing report files, per-vacancy deliverables, `audit/trace.json`, `audit/retry.json`, `audit/trace.txt` and unrelated files copies only the approved report artifacts.

### JH-070 — Published fields.json can expose applicant form values

- Status: Confirmed privacy risk when a report remote is configured; actual remote visibility depends on the user's remote configuration.
- Evidence:
  - `daily-report-format.md` defines `fields.json` as containing form-field answers as well as workflow metadata.
  - `job-apply/SKILL.md` fills fields from `applicant` and `applications.screening`, including identity, email, phone, location and other candidate-provided values, and stores form evidence in the vacancy's `fields.json`.
  - `.opencode/scripts/report-publish.sh` explicitly allows and copies every `fields.json` file from a run folder to `common.reportRepo` without redaction or a private-repository check.
  - `README.md` tells users that only that day's report is committed and pushed, but the publisher allowlist also copies per-vacancy `fields.json`, `cover-letter.json`, PDFs and `jd.txt`; the actual publication scope is broader than that description.
- Risk: If `common.reportRepo` is public or accessible beyond the user, publishing a run can expose applicant personal data and application answers.
- Direction: Keep `fields.json` local and exclude it from remote publishing entirely. Do not rely on the report remote being private unless that is explicitly enforced and verified. Document the complete published artifact set accurately in all README variants.
- Acceptance: A publish fixture containing synthetic name, email, phone, address and screening answers in `fields.json` leaves none of those values in the remote; local evidence remains intact.

### JH-072 — Step 1 still refers to an undefined `appliedOn` skip source

- Status: Confirmed stale / ambiguous deduplication instruction on current main.
- Evidence:
  - `.opencode/skills/job-discovery/SKILL.md` §2 defines the active applied set as rows in today's `reports/applications/YYYY-MM-DD.md`, keyed by normalized company + title + city.
  - `job-discovery/references/job-index-and-audit.md` explicitly retires `reports/job-index.json` and limits normal cross-run dedupe to the previous job-search run's `job-audit.md` plus today's applications log. Its application-log schema uses the columns `Status` and `Applied at`, not an `appliedOn` field.
  - `job-apply/SKILL.md` uses `appliedOn` as per-vacancy `fields.json` metadata, while `.opencode/skills/job-discovery/references/step-1-collect.md` §4 says cards “with `appliedOn` set” are skipped without specifying whether it means that per-vacancy metadata, the retired index, or the applications log. README also describes the application log as storing `appliedOn`, which does not match the documented table schema.
- Risk: The stage reference can be interpreted as requiring a lookup in the retired job index or in an unspecified per-vacancy record, contradicting the authoritative skip-source contract.
- Direction: Replace the `appliedOn` phrase with the explicit active rule: skip only keys in the previous-run audit set or today's applications log; keep cross-source skips tied to today's log. Do not add a new historical lookup.
- Non-goals: Do not expand the rolling previous-run window or add automatic interrupted-run recovery.
- Acceptance: No active Discovery instruction refers to an undefined `appliedOn` source; fixtures use only the previous-run `job-audit.md` and today's application log under the approved policy.

### JH-074 — Step 1 hardcodes LinkedIn filter labels instead of resolving config

- Status: Confirmed config-contract mismatch; impact occurs when a valid configuration differs from the shipped example defaults.
- Evidence:
  - `.opencode/skills/job-discovery/references/step-1-collect.md` §2 resolves the effective lookback and says to apply only filters enabled in the platform config, but its verification checklist hardcodes LinkedIn `Past 24 hours` and `Full-time` as mandatory active pills.
  - `.opencode/skills/job-discovery/references/linkedin.md` §2 maps `lookbackHours` to `Past 24 hours`, `Past week`, `Past month` or no date filter, and applies employment types only when `common.employmentTypes` is a real subset.
  - The shipped example happens to use a 24-hour lookback and `Full-time`, but the config schema permits other lookbacks and employment-type subsets.
- Risk: A valid non-default config can be incorrectly rejected as an unfiltered source, or the agent can apply a filter the user did not configure.
- Direction: Derive expected LinkedIn filter pills from the resolved lookback and enabled filter set. Require date only when the effective lookback maps to a date bucket; require exactly the configured employment types only when that filter is enabled.
- Non-goals: Do not change the user's configured search scope, matching rules or platform-specific filter mappings.
- Acceptance: Fixtures cover 24-hour / Full-time, 48-hour / Full-time, 7-day / multiple employment types, empty employment types and a lookback above the platform's date-filter range; the expected active pills follow config exactly.

### JH-075 — Title-filter `excludeWords` is missing from the tracked config contract

- Status: Confirmed configuration-contract gap on current main.
- Evidence:
  - `.opencode/agents/job-hunter.md`, `.opencode/skills/job-discovery/references/step-2-merge-filter.md`, `.opencode/skills/job-discovery/references/step-3-jd-review.md` and the README all refer to `common.jobTitles.excludeWords` as an active title gate.
  - `job-hunter.config.example.json` does not include `excludeWords`, and the repository does not define a default value or a canonical list for the key. The top-level Discovery Skill documents `include`, `shallowExclude` and `earlyStrictMatch` but does not define the `excludeWords` contract.
- Risk: A clean configuration copied from the tracked example has no `excludeWords` value, so the title gate's behavior depends on an undocumented absent-key/default interpretation. The listed Lead / Staff / Principal exclusions may be silently disabled or applied as an implicit hardcoded list.
- Direction: Choose one explicit contract: either define `excludeWords` with documented defaults and add it to the example/config validation, or make the exclusion list a fixed rule owned by the stage reference and remove the nonexistent config-key references. Do not silently mix both models.
- Non-goals: Do not change the user's accepted role family or broaden/narrow title matching as part of this audit finding.
- Acceptance: The active Skill, stage references, example config, README and config validator agree on whether excluded seniority/role words are configurable; tests cover both the default and any configured override.

### JH-076 — Full-stack alignment gate can require technologies absent from the JD

- Status: Confirmed contradictory validation logic on current main.
- Evidence:
  - `.opencode/skills/cover-letter/scripts/alignment.py` sets `fullstack` when the word appears anywhere in the JD text or role title.
  - For every such posting, it requires `core_tech` to name React, TypeScript and Node.js, regardless of which technologies the JD actually mentions.
  - The same function then rejects any `core_tech` term that is not grounded in the saved JD. A full-stack JD that mentions React and Node.js but not TypeScript therefore cannot satisfy both checks.
  - `fields.md` and the Skill define `core_tech` as JD-grounded role metadata, and the alignment script itself says a stack the posting never asked for is a relevance problem.
- Risk: A valid full-stack application can fail the Cover Letter alignment gate solely because the posting does not mention all three preferred technologies, even though its actual requirements are accurately represented.
- Direction: Keep `core_tech` strictly grounded in the JD. Remove the unconditional React / TypeScript / Node.js requirement, or define a separate, explicitly justified full-stack policy that does not contradict the JD-grounding check.
- Non-goals: Do not add technologies to the JD, alter the user's fixed P2, or turn `core_tech` into P3 writing content.
- Acceptance: A full-stack JD mentioning React + Node.js but not TypeScript passes when `core_tech` contains only those grounded terms; a full-stack JD that mentions all three can include all three; an unmentioned technology is never required or accepted as JD-grounded.

### JH-077 — Automated review does not enforce the documented P3 word budget

- Status: Confirmed validation-coverage gap on current main.
- Evidence:
  - `p3-guidance.md` defines English P3 as 60–85 words and German P3 as 30–45 words, reduced to 25–35 words when the A2 sentence is included in P4.
  - `check_letter.py` validates only `len(contribution.split()) >= 8`; it does not enforce the language-specific P3 minimum or maximum.
  - `review.md` says the scripts own automated checks, tells reviewers not to duplicate or override them manually, and its manual checklist does not include P3 word count.
- Risk: A P3 paragraph outside the documented budget can pass the required automated review as long as the overall letter still fits the page and total word count.
- Direction: Validate `contribution` against the documented P3 range using the normalized letter language and `jd_requires_fluent_german` flag. Keep the renderer's overall page geometry and total word limit as separate checks.
- Non-goals: Do not change the approved P3 ranges or fixed paragraph text.
- Acceptance: Boundary fixtures cover English 59/60/85/86 words, German 29/30/45/46 words, and German with A2 24/25/35/36 words; only the documented ranges pass.

### JH-078 — P3 company-name requirement is not enforced by the validators

- Status: Confirmed validation-contract gap on current main.
- Evidence:
  - `p3-guidance.md` requires the target company name in P3.
  - `check_letter.py` checks only that `contribution` has at least eight words and that it shares at least one content word with the selected JD requirements; it does not check that the contribution names the target company.
  - `check_batch.py`'s module docstring claims the per-letter checker requires P3 to name the company and use at least two JD-specific terms, but the current per-letter checker does not implement those checks.
  - `review.md`'s manual checklist does not explicitly ask the reviewer to verify that the target company is named in P3.
- Risk: A P3 that never names the target employer can pass the required automated checks, while the batch checker documentation gives a false impression that this invariant is enforced.
- Direction: Enforce the approved P3 company-name requirement in the per-letter checker, using the normalized target company name and a clear failure message. Correct the batch-check docstring to describe only checks actually performed; do not introduce a new two-term requirement unless it is explicitly adopted in the guidance.
- Non-goals: Do not require the company name to appear in every sentence; do not accept generic company-swappable P3 text merely because the name is inserted mechanically.
- Acceptance: A P3 naming the correct target company passes; a P3 omitting it fails; a P3 naming a different company fails; natural punctuation/case variants are handled without false negatives.

### JH-079 — Batch cover-letter check can exit successfully after unreadable input

- Status: Confirmed by isolated fixture execution of the current-main script; unreadable input returns exit code 0. Fix PR: [#29](https://github.com/aoda-zhang/Job-hunter/pull/29) makes unreadable inputs fail and adds focused tests; per-letter validation is still not invoked by the batch checker.
- Evidence:
  - `check_batch.py` prints `FAIL unreadable` when a `cover-letter.json` cannot be parsed, but it does not add that failure to a collection used to determine the final result.
  - The final exit status is computed only as `ok = not duplicates`, so a batch containing an unreadable letter and no duplicate P3 returns exit code 0.
  - Runtime reproduction using the exact current-main `check_batch.py` source: one malformed `cover-letter.json` printed `FAIL unreadable` but returned exit code `0`; a separate two-letter duplicate-P3 fixture returned exit code `1` as expected.
  - The batch script only compares exact `contribution` strings; it does not invoke `check_letter.py` for each letter. `review.md` presents `check_batch.py` as the batch command without separately requiring a per-letter check loop.
- Risk: A batch can be reported as passing while one or more letters are unreadable or have not undergone the per-letter language, layout, P1/P4, grammar and JD-alignment checks.
- Direction: Make every unreadable input a hard batch failure and ensure batch review runs the per-letter checker for every discovered letter before checking cross-letter P3 duplication, or explicitly require and document both commands as mandatory batch gates. PR #29 addresses unreadable-input exit status only; per-letter checker invocation remains open.
- Non-goals: Do not change duplicate-P3 matching semantics or the per-letter validation rules.
- Acceptance: A batch with one valid letter passes; unreadable JSON, missing PDF, per-letter validation failure and duplicate P3 each produce a non-zero exit; the final summary reports all failed paths.

### JH-082 — Form, cover-letter and report pipelines have no regression fixtures

- Status: Confirmed test-coverage gap on current main. Open Draft PRs #23–#29 and #32–#34 add focused publisher, Desktop, privacy, form-profile, batch-failure, dropdown, scheduler-readiness and audit-integrity tests; none are merged, and browser / full-pipeline coverage remains absent.
- Evidence:
  - The current main branch contains only `.opencode/scripts/test-coverage-guard.sh`; there is no merged dedicated local fixture suite for the other critical workflows.
  - No automated fixtures exercise `form-scan.js`, `form-fill.js`, `form-fill.sh`, `form-upload.sh`, the cover-letter `render.py` / `check_letter.py` / `alignment.py` / `check_batch.py` pipeline, or `report-publish.sh` / `copy-report-to-desktop.sh`.
  - The static audit has identified correctness and privacy-boundary issues in these paths (including JH-020, JH-021, JH-071, JH-076–JH-079 and JH-068–JH-070), but no existing tests would detect regressions in them.
- Risk: These high-impact paths can change without deterministic feedback. Manual review alone does not reliably catch fabricated candidate answers, invalid form mapping, failed uploads, cover-letter gate regressions, or publication of private artifacts.
- Direction: Add focused local fixtures at the script boundaries: candidate-data mapping and unknown-answer handling; form selection / upload failure propagation; cover-letter language, fixed paragraphs, P3 budgets and batch failures; publisher privacy allowlists and Desktop-copy artifact boundaries. Provide one simple local command to run the relevant checks before merging changes.
- Non-goals: Do not add tests for lifetime Submitted-history dedupe or automatic interrupted-run recovery; preserve the user-approved previous-run-only audit policy.
- Acceptance: Each critical script has deterministic positive and negative fixtures; privacy tests use synthetic personal data; the local test command fails on any fixture failure and reports the affected script / case.

### JH-083 — Plugin and Skill documentation contains broken paths

- Status: Confirmed documentation-only issue; low priority because the affected plugin paths are disabled and do not affect the normal local Discovery / Apply workflow.
- Evidence:
  - `.opencode/plugins/README.md` links to `./free-model-filter`, `./coding-model-filter` and `./context-window-filter`, and its setup example registers those paths under `./plugins/`.
  - The tracked tree contains those three plugin directories only under `.opencode/plugins-disabled/`; they do not exist under `.opencode/plugins/`. Only `auto-model-switch` remains in the active plugin directory.
  - The README still describes four active plugins and presents the moved plugins in its active load-order example without explaining that they are disabled.
  - README variants document optional feed features that the user has now explicitly requested to remove; delete those sections and their setup instructions rather than repairing their links.
  - `.opencode/agents/job-hunter.md` tells the agent to run `scripts/render.py` without the cover-letter Skill's directory prefix; the actual script is `.opencode/skills/cover-letter/scripts/render.py`.
- Risk: Following the README produces broken relative links and a plugin configuration that points to missing directories; readers may believe disabled plugins are active.
- Direction: Align every retained path with the tracked layout. Document disabled plugins with correct `../plugins-disabled/...` links and keep active setup examples limited to existing directories; remove feed Skill references entirely and use the correct cover-letter renderer path.
- Acceptance: Every documented plugin / Skill / script path resolves in the repository; setup examples reference only existing active plugin directories; disabled plugin status is explicit.

### JH-084 — Configured application answers are missing from the deterministic filler

- Status: Confirmed mapping-coverage gap on current main.
- Evidence:
  - `job-apply/SKILL.md` §5 defines configured answers for `applicant.currentEmployer` and screening fields including `weeklyHours`, `criminalRecordDeclaration`, `additionalEmployment`, `workStylePreference`, `highestEducation`, `bachelorDegreeType`, `willingToRelocate`, `requiresRelocationSupport`, `heardOfCompanyBefore`, `remoteExperience`, `cloudYears`, `techYears`, `governmentEmployee`, `referredBy`, `backgroundCheckConsent`, `interviewRecordingConsent`, `projectHighlights`, `officeAttendance`, `motivation` and `workPermitStatus`.
  - `.opencode/scripts/form-fill.sh` builds a profile containing only a subset of those values; most of the listed configured answers are not passed into the generated `form-fill.js` profile.
  - `.opencode/scripts/form-fill.js` has no matching rules for many of those fields, so a required field can be reported as `no rule` / skipped even though the corresponding value exists in `job-hunter.config.json`.
  - `form-scan.js` also lacks many of these mappings, so the scan/fill output does not provide a deterministic path for configured answers.
  - The scanner and filler also disagree on field identity: `form-scan.js` tests the generic `given name` rule before the Chinese/CJK-specific rule, so a `Chinese given name` label is mapped to `first_name`; it has no separate phone-country-code rule, so a `Phone country code` label can be mapped as `phone`. `form-fill.js` orders the CJK rule first and has a separate `phone_country_code` rule.
- Risk: Required application questions can remain unanswered or be treated as unanswerable despite having an explicit configured value. This creates unnecessary blockers and makes the standard scan → fill → verify pipeline incomplete.
- Direction: Complete the mapping from the Apply field contract to the generated profile and scanner/filler rules. For any field intentionally handled manually, define that explicitly and ensure the workflow uses the configured value rather than treating it as unknown.
- Non-goals: Do not invent missing values, change the user's configured answers, or auto-answer fields that the Skill says must remain unanswered when null.
- Acceptance: Fixtures cover every supported §5 config-backed field; when a value exists it is passed to the filler and mapped to the correct label, when absent a required field remains unresolved, and scanner output never claims a field is fillable unless the filler or an explicit manual handler can fill it.

### JH-085 — Auto-model-switch probes undocumented session APIs

- Status: Confirmed static API-contract mismatch; runtime behavior and the plugin's installed-SDK type-check remain unverified.
- Evidence:
  - .opencode/plugins/auto-model-switch/index.ts casts ctx.session to any and probes send, submit, resubmit and retryTurn after switching models.
  - The current official V2 server-plugin reference documents ctx.session.prompt(...) for submitting a user prompt and ctx.session.context(...) for reading session messages; it does not document those four probed methods.
  - The plugin attempts to read message history from ctx.session.get(...) (messages, turns or history fallbacks), but the official Session API returns SessionInfo from get(); transcript messages are retrieved with ctx.session.context({ sessionID }).
  - Because the attempted resend path depends on finding a message payload in the get() result, it is likely unreachable with the documented response shape. Even if a payload were found, send/submit/resubmit/retryTurn are not methods in the documented SessionContext interface; ctx.session.prompt(...) is the documented user-prompt admission method.
  - The README's statement that the failed message is not resent automatically is consistent with the documented behavior of the current implementation; the dead/unsupported resend attempt should be removed unless automatic resubmission is deliberately selected and tested.
  - The event names used by the plugin — model.updated, session.model.selected, session.step.failed and session.execution.failed — are present in the current OpenCode event schema. Do not classify these event names as API mismatches.
  - JH-086 records a separate documentation mismatch: both plugin READMEs claim model transforms do not see earlier removals and that `editor.list()` always returns the raw model set. The current official V2 server-plugin docs say transforms build on earlier registrations, `ctx.model.list()` reflects registrations so far, and model transforms run in order over the active-provider candidate collection.
  - Official references: https://opencode.ai/docs/build/plugins/server/ and https://github.com/anomalyco/opencode/blob/dev/packages/schema/src/session-event.ts
- Risk: The `any` cast hides API drift and leaves dead, undocumented retry code in the plugin. This is not evidence that the failed prompt is currently retried; the documented behavior remains a model switch for the next prompt.
- Direction: Preserve the README's current next-prompt-only behavior unless the user explicitly chooses otherwise. Remove the message-history lookup and undocumented resend probes; if resubmission is later required, retrieve messages with `ctx.session.context()` and use the documented `ctx.session.prompt()` method with deliberate duplicate-delivery semantics.
- Non-goals: Do not change model ranking, retry thresholds, or failure-event selection as part of this API-conformance finding.
- Acceptance: Type-check against the supported @opencode/plugin version with no any-based API probing; fixture/runtime checks prove the chosen next-prompt or resubmission behavior; README matches the observed behavior.

### JH-086 — Plugin model-transform documentation mismatch (withdrawn)

- Status: Withdrawn after checking the official V2 SDK type definition; not a defect.
- Evidence:
  - The initial concern was that the plugin READMEs said `ModelEditor.list()` includes candidates disabled by earlier transforms.
  - The official SDK type at https://github.com/anomalyco/opencode/blob/dev/packages/plugin/src/promise/model.ts explicitly defines `ModelEditor.list()` as returning candidates from available providers, including models disabled by earlier transforms. The official server-plugin docs also state that disabled candidates remain editable until all transforms finish.
  - The README's distinction between `editor.list()` and `ctx.model.list()` is therefore consistent with the model-transform contract. No incorrect transform-order claim is established.
- Disposition: Do not change either plugin README or model-ranking implementation for this concern.
- Validation: Source-level contract check only; the active plugin still requires an SDK type-check and runtime test under A11.

### JH-087 — README describes a combined four-session schedule as the normal scheduled run

- Status: Confirmed documentation / scheduler-model mismatch on current main.
- Evidence:
  - `README.md` says the daily job always runs four OpenCode sessions in one fixed sequence: LinkedIn Discovery, LinkedIn Apply, Indeed Discovery, Indeed Apply. `README.zh-CN.md` repeats the same claim.
  - `.opencode/scripts/apply-schedule.sh` creates two independent launchd jobs: `ai.jobhunter.daily` sets `JOB_HUNTER_PHASES=linkedin`; `ai.jobhunter.indeed` sets `JOB_HUNTER_PHASES=indeed`.
  - Each scheduled source invocation therefore runs its own Discovery and Apply sessions. The four-session sequence applies only when `daily-run.sh` is invoked with both source phases enabled, not to each normal scheduled invocation.
- Risk: The README gives the wrong operational model for source schedules and makes the user's weekly Indeed run appear coupled to the LinkedIn daily run.
- Direction: Update all README variants to explain the two independent source schedules and the two sessions per selected source. Describe combined/manual execution separately only if it remains supported.
- Non-goals: Do not change launchd schedules, add concurrency or a queue, or change the user's LinkedIn-daily / Indeed-weekend operating model.
- Acceptance: Each README's schedule explanation matches the generated launchd jobs and states which source runs in each scheduled invocation.

### JH-088 — German README documents a nonexistent schedule key

- Status: Confirmed documentation defect on current main.
- Evidence:
  - `README.de.md` §10 tells users to change `schedule.time` to change the daily run time.
  - The tracked example config defines `schedules.linkedinJobSearch.times` and `schedules.indeedJobSearch.times`; there is no `schedule.time` key.
  - `.opencode/scripts/apply-schedule.sh` reads the two source-specific schedule blocks.
- Risk: A German-language user following the FAQ edits a key that the scheduler never reads, so the launchd schedule remains unchanged.
- Direction: Replace `schedule.time` with the correct source-specific keys and explain that `.opencode/scripts/apply-schedule.sh` must be run after changing them.
- Non-goals: Do not change schedule defaults or merge the independent LinkedIn and Indeed schedules.
- Acceptance: Every documented schedule key exists in the example config and is consumed by the scheduler; the German FAQ accurately distinguishes LinkedIn and Indeed.


### JH-089 — Withdrawn as duplicate

- Status: Withdrawn during the 2026-12-12 duplicate review; not an independent finding.
- Consolidated into: JH-024.
- Reason: Same SELECT option-index fallback; consolidated into JH-024.


### JH-090 — Initial model ranking is cached without reloading the model transform

- Status: Confirmed control-flow defect on current main; OpenCode runtime reproduction remains outstanding.
- Evidence:
  - `.opencode/plugins/auto-model-switch/index.ts` registers the `ctx.model.transform` callback at line 140. The callback reads `rankedCache` and returns without changing the default or model names when that cache is empty.
  - The initial cache population occurs later at line 328 through `await refreshCache()`. `refreshCache()` updates `rankedCache` and `cacheKey`, but does not call `ctx.model.reload()`.
  - The only reload path is `refreshAndReload()`, which returns early when `refreshCache()` reports that the model-list key has not changed. The delayed checks at line 330 therefore see the already-populated key and do not reload the transform.
  - The official OpenCode V2 server-plugin reference states that model transforms are replayed when the model registry is rebuilt and that `ctx.model.reload()` replays active transforms. It also directs plugins to reload after captured transform inputs change.
- Risk: On a normal startup where the initial model list is stable, the transform first runs while `rankedCache` is empty. The later cache fill is not applied to the model registry, so the best model may not be pinned as default and rank labels may not appear until a later model-list change triggers a reload.
- Direction: After the initial ranked cache is populated, explicitly reload the model registry once so the registered transform replays with populated data. Keep subsequent reloads conditional on a real cache change.
- Non-goals: Do not change ranking weights, tier thresholds, model eligibility, retry counts or fallback order.
- Acceptance: (1) On a clean startup with a stable model inventory, the default is pinned and every active model receives the correct rank label; (2) delayed checks with an unchanged inventory do not cause repeated reloads; (3) a later model inventory change refreshes the cache and reapplies the transform; (4) a fixture with an empty initial cache proves the first transform pass is not the final applied state.


### JH-091 — Model ranking cache ignores changes to ranking inputs

- Status: Confirmed cache-invalidation gap on current main; a provider metadata-change runtime fixture remains outstanding.
- Evidence:
  - `.opencode/plugins/auto-model-switch/index.ts` calculates ranking from each model's context limit, model ID/name, reasoning capability and output limit through `contextScore`, `codingScore` and `outputOf`.
  - `refreshCache()` builds `cacheKey` only from `providerID/id`. If a provider refresh changes a model's context limit, name, reasoning capability or output limit without changing its ID, the key remains identical.
  - When the key is identical, `refreshCache()` returns `false` before replacing `rankedCache`; `refreshAndReload()` then skips `ctx.model.reload()`.
  - The plugin subscribes to `model.updated`, but that event still cannot refresh ranking when the model identifiers remain unchanged.
- Risk: The displayed rank labels, pinned default and fallback ordering can remain based on stale model metadata after a provider refresh, even though the ranking inputs have changed.
- Direction: Invalidate the cache using the actual ranking inputs (or a stable fingerprint of the relevant model metadata), then replace `rankedCache` and reload only when that fingerprint changes.
- Non-goals: Do not reload on every poll when the ranking data is unchanged; do not change the ranking formula or provider inventory.
- Acceptance: (1) Changing context limit with IDs unchanged recomputes rank and default; (2) changing name/reasoning/output metadata recomputes the relevant ranking/tie-break; (3) an unchanged inventory does not reload repeatedly; (4) fallback order matches the refreshed ranking.


### JH-092 — Withdrawn as duplicate

- Status: Withdrawn during the 2026-12-12 duplicate review; not an independent finding.
- Consolidated into: JH-025.
- Reason: Same first-file-input targeting and page-wide upload verification; consolidated into JH-025.


### JH-093 — A notice period expressed in months is approximated as 30-day blocks

- Status: Confirmed date-calculation defect on current main; calendar-boundary fixtures remain outstanding.
- Evidence:
  - `.opencode/scripts/form-fill.sh` parses a notice period with a `month` unit and converts it to `n * 30` days before adding it to the current date.
  - `.opencode/skills/job-apply/SKILL.md` §4e-ter requires the earliest start date to be calculated from the configured notice period using date arithmetic; its examples include both day-based and month-based durations.
  - A calendar month is not a fixed 30-day duration. The current conversion can produce an earliest start date that differs from the configured one-month period, depending on the current month and day.
- Risk: The form filler can submit an incorrect earliest availability date when the configured notice period is expressed in months rather than days or weeks.
- Direction: Handle month units with calendar-aware month arithmetic and an explicit end-of-month rule; keep day and week units as day-based durations. Do not silently reinterpret a month as 30 days.
- Non-goals: Do not change the user's configured notice period or invent a fallback when it is missing; the missing-period behavior remains covered by JH-021.
- Acceptance: (1) Tests cover one month from short and long months; (2) tests cover end-of-month dates and leap years; (3) day and week durations remain exact; (4) output matches the defined calendar-month rule and is not affected by machine locale.


### JH-094 — Delayed model refresh timers survive plugin cleanup

- Status: Confirmed lifecycle-cleanup gap on current main; unload-timing fixture remains outstanding.
- Evidence:
  - `.opencode/plugins/auto-model-switch/index.ts` schedules three one-shot callbacks at 3, 10 and 30 seconds using `setTimeout()`, but does not retain the timer handles.
  - The plugin cleanup returned from `setup` only calls `controller.abort()` for the event subscription. It does not cancel the pending timers or guard their callbacks after disposal.
  - The timer callback invokes the async `refreshAndReload()` without awaiting its promise. Its current internal operations catch model-list and model-reload errors, so this audit does not establish an unhandled-rejection defect; the confirmed issue is that callbacks can outlive the plugin instance.
  - The official OpenCode server-plugin lifecycle documentation defines the returned cleanup function as the unload hook and demonstrates clearing scheduled work from that cleanup.
- Risk: If the plugin is disabled or reloaded before a delayed check fires, the old instance can still call `refreshAndReload()` against its stale context after unload, causing unnecessary model-list / registry activity and potentially overlapping with the replacement instance.
- Direction: Retain all timeout handles and clear them in the returned cleanup; add a disposed guard if an asynchronous refresh may already be in flight.
- Non-goals: Do not change the 3/10/30-second delays or the model-refresh policy; do not claim an unhandled rejection without a reproducing path.
- Acceptance: (1) Unloading before each scheduled delay prevents the old callback from listing or reloading models; (2) active plugin instances still run each delayed check; (3) cleanup remains safe when called more than once; (4) any future uncaught async failure has an explicit rejection handler.


### JH-095 — Withdrawn as duplicate

- Status: Withdrawn during the 2026-12-12 duplicate review; not an independent finding.
- Consolidated into: JH-029 / JH-030.
- Reason: Requiredness detection duplicates JH-029; missing-answer blocker reporting is covered by JH-030.


## 8. Current implementation PR handling

PR #18 (refactor(job-hunter): split apply skill and align execution policy) was created before this audit baseline existed and contains multiple concerns:

- Primary Agent cleanup.
- Apply reference extraction.
- Policy checker updates.
- Scheduler prompt updates.
- Example config changes.

Keep PR #18 as Draft / not mergeable while this plan is reviewed. Treat it as a working implementation branch, not as proof that the changes are accepted. After this audit plan is agreed:

1. Rebuild focused branches from the accepted base.
2. Move each coherent change into its own PR in the sequence above.
3. Close or supersede PR #18 only after all useful changes have been safely transferred and verified.
4. Do not lose commits or discard work until the replacement PRs contain the corresponding reviewed changes.

## 9. Change log

| Date | Change |
|---|---|
| 2026-12-12 | Rechecked Feed removal scope across the active scheduler, expiry / publishing scripts, primary Agent, Discovery Skill and references, report format, config, ignore rules and four README variants. Confirmed feed-only previous-run exceptions in Discovery must also be removed while preserving the normal previous-run `job-audit.md` dedupe rule. No Feed implementation has been deleted in this audit PR. |
| 2026-12-12 | Extended the baseline review matrix beyond JH-046 to cover the later findings, withdrawn / intentional dispositions, and JH-P02 so every recorded audit item has an implementation destination or explicit no-implementation decision. |
| 2026-12-12 | Inspected the only tracked regression harness and recorded JH-096: it deletes a fixed-date reports directory and truncates the matching application log before / after tests without preserving pre-existing data. Static source confirmation; sentinel-preservation fixture remains outstanding. |
| 2026-12-12 | Refreshed A11 against the current official OpenCode Config / Agents / Skills / Plugins / V2 server-plugin docs and live config schema. Confirmed `experimental.todo` and the local plugin package/options shape are documented; confirmed default-agent fallback requirements (JH-P02), documented session methods (JH-085), transform reload contract (JH-090), and cleanup hook contract (JH-094). The current transform-order docs corroborate JH-086's withdrawn disposition. This remains static documentation/schema review, not a local CLI or SDK validation. |
| 2026-12-12 | Cross-checked the early config findings and withdrew JH-006 as a duplicate of JH-010. The stale `applications.requireNoAccount` key is retained in JH-010's evidence so account-creation defaults, credentials and fallback behavior are fixed under one contract. |
| 2026-12-12 | Rechecked auto-model-switch lifecycle cleanup: recorded JH-094 because the three delayed model-refresh timers are not retained or cleared by the plugin unload hook. Static lifecycle comparison with OpenCode's documented cleanup contract; unload-timing fixture remains outstanding. |
| 2026-12-12 | Rechecked form-profile date arithmetic: recorded JH-093 because notice periods expressed in months are converted to fixed 30-day blocks rather than calendar months. Expanded JH-021 evidence for hardcoded consent and U.S.-person answers. Static source comparison; date-boundary fixtures remain outstanding. |
| 2026-12-12 | Extended JH-021 evidence after comparing `form-fill.sh` with the Apply start-date fallback contract: the fabricated 30-day default also overrides a valid configured `earliestStartDate` when `noticePeriod` is empty. This is the same fabricated-default root cause, not a new finding. Static source comparison; start-date precedence fixtures remain outstanding. |
| 2026-12-12 | Extended JH-021 evidence after comparing `form-fill.sh` with the Apply start-date fallback contract: the fabricated 30-day default also overrides a valid configured `earliestStartDate` when `noticePeriod` is empty. This is the same fabricated-default root cause, not a new finding. Static source comparison; start-date precedence fixtures remain outstanding. |
| 2026-12-12 | Rechecked form-upload targeting and verification: recorded JH-092 because the helper clicks a label-matched control but independently selects the first file input, then reports success if any file input contains a file. Static source confirmation; multi-file browser fixtures remain outstanding. |
| 2026-12-12 | Inspected auto-model-switch cache invalidation: recorded JH-091 because the cache key includes only provider/model IDs while ranking also depends on context, name, reasoning capability and output limit; metadata-only updates therefore leave the ranked cache stale. Static source confirmation; provider-refresh fixtures remain outstanding. |
| 2026-12-12 | Compared auto-model-switch startup ordering with the official OpenCode V2 model-transform lifecycle: recorded JH-090 because the transform first runs against an empty ranked cache, while the later initial cache fill does not trigger `ctx.model.reload()`; unchanged delayed checks then skip reload. Static control-flow confirmation; clean OpenCode runtime reproduction remains outstanding. |
| 2026-12-12 | Rechecked the deterministic form filler against its no-guess policy: recorded JH-089 because an unmatched configured `SELECT` label falls back to option index 1 and is reported as filled without verifying the option text. Static source comparison; option-selection fixtures remain outstanding. |
| 2026-12-12 | Initial P0 findings and proposed review workflow recorded. Confirmed findings are based on the initial inspection and must be revalidated against the latest main before implementation. |
| 2026-12-12 | Revalidated language-ordering scope against current main and scheduler: recorded JH-008, a confirmed contradiction between cross-source global-queue instructions and source-scoped scheduled Discovery/Apply cycles. |
| 2026-12-12 | Continued JH-A01 inspection: recorded JH-009, a confirmed wording conflict between JD-language classification and the required post-classification report ordering. |
| 2026-12-12 | Reviewed PR #18's config diff and extracted account policy: recorded JH-010, an enabled account-creation example with blank credentials and a fallback condition that does not apply when the empty block exists. |
| 2026-12-12 | Scheduler review identified Potential JH-P01: combined LinkedIn + Indeed wrapper invocations reuse one report folder; report preservation across the second Discovery remains to be reproduced before any code change. |
| 2026-12-12 | Reviewed apply-schedule.sh and daily-run.sh lock behavior; recorded Potential JH-P03 because simultaneous or overlapping LinkedIn / Indeed launchd jobs may cause one source invocation to exit on the shared lock without an automatic retry. |
| 2026-12-12 | Inspected the repository default-agent setting and tracked agent paths; recorded Potential JH-P02 pending confirmation of global/user-level OpenCode agent resolution. |
| 2026-12-12 | Completed a focused Discovery instruction comparison and recorded JH-011: matching rules are duplicated across the top-level Skill and the mandatory step-2 / step-3 references. |
| 2026-12-12 | Reviewed PR #18's Primary Agent diff against Discovery entrypoints and recorded JH-012: the manual-run live scheduler-lock check is removed but not relocated. |
| 2026-12-12 | Compared Apply's general coverage-loop rule with §4g and PR #18's extracted retry reference; recorded JH-013, a confirmed conflict between manual continuation and post-audit stop instructions. |
| 2026-12-12 | Started JH-A02 review of open PR #14 and recorded JH-014 (German A2 P3 lower-bound mismatch) and JH-015 (P3 validator accepts more than the required two dynamic sentences). |
| 2026-12-12 | Compared current-main and PR #14 P3 guidance with the user's first-person requirement; recorded JH-016 because the dynamic sentences are not explicitly constrained to first-person voice. |
| 2026-12-12 | Reviewed PR #14's P2 anti-repetition validator against its required company-name check; recorded JH-017, which prevents a valid Manulife-targeted P3 from passing. |
| 2026-12-12 | Compared current-main and PR #18 Primary Agent routes; recorded JH-018 because explicit standalone Cover Letter requests no longer route to the cover-letter skill. |
| 2026-12-12 | Compared the config example and README against active Discovery / Apply / Indeed instructions; recorded JH-019 for stale or unsupported settings and mismatched documentation. |
| 2026-12-12 | Audited form-fill.sh / form-fill.js against the candidate-data rules; recorded JH-020 (hardcoded China and unsafe phone-prefix stripping) and JH-021 (fabricated personal answers). |
| 2026-12-12 | Compared the form filler’s nationality/citizenship mapping with the Apply field contract: recorded JH-071 because citizenship fields are mapped to the free-text nationality value and the configured citizenship list is not passed to the filler. |
| 2026-12-12 | Compared the Apply field contract with the deterministic form scripts: recorded JH-084 because many configured screening values are documented as answerable but are not passed to or mapped by form-fill.js. |
| 2026-12-12 | Reviewed the current-main repository test tree and open PR validation statements; recorded JH-022 because regression tests are concentrated on the Apply coverage gate and most critical workflows lack automated coverage. |
| 2026-12-12 | Added a concise-writing standard: short, direct, non-repetitive instructions with one authoritative rule location; preserve all behavior and safety constraints. |
| 2026-12-12 | Continued JH-A05 form-pipeline audit: recorded JH-023 (filler processes fields across all visible forms) and JH-024 (failed select matching falls back to option index 1). |
| 2026-12-12 | Continued JH-A05 inspection: recorded JH-025 because the upload helper selects the first file input rather than the input associated with the requested document field, and verifies attachment page-wide. |
| 2026-12-12 | Compared form-scan.js and form-fill.js mapping rules: recorded JH-026 because the scanner marks some required labels as mapped although the filler has no corresponding rule. |
| 2026-12-12 | Reviewed form-upload.sh failure paths: recorded JH-027 because failed attachment verification is printed but not converted to a failing exit status, and tail pipelines can mask browser command errors. |
| 2026-12-12 | Reviewed checkbox/radio matching: recorded JH-028 because identified inputs are searched as containers (excluding themselves), while controls without IDs are matched page-wide without using the field label. |
| 2026-12-12 | Compared required-field detection in form-scan.js and form-fill.js: recorded JH-029 because the filler ignores required markers present only in the associated label. |
| 2026-12-12 | Reviewed form-fill.js result construction: recorded JH-030 because required fields with a known mapping but no configured value appear in skipped, not unmappedRequired. |
| 2026-12-12 | Reviewed ordinary field locator logic: recorded JH-031 because fields without an id are skipped even when the scanner identifies a usable name. |
| 2026-12-12 | Reviewed scanner label fallback and required detection: recorded JH-032 because asterisk detection can consume shared ancestor text containing neighboring field labels. |
| 2026-12-12 | Continued JH-A05 outcome-record review: recorded JH-033 because log-backed Submitted/Skipped outcomes can pass coverage without the mandatory applyAttemptedAt field, and JH-034 because the Skill contradicts itself on timestamps for read-only inspection. |
| 2026-12-12 | Continued Apply audit-trail review: recorded JH-035 because successful submissions are required to write per-item verification to fields.json before submit, but the same workflow then discards that file and the coverage gate does not validate retained verification evidence. |
| 2026-12-12 | Continued attempts[] validation review: recorded JH-036 because the coverage gate accepts entries missing required action or result fields, despite the Skill defining both as mandatory per-step evidence. |
| 2026-12-12 | Reviewed daily-report and applications-log coverage matching; recorded JH-037 because duplicate report rows can reuse one matching applications-log outcome and each count as attempted. |
| 2026-12-12 | Reviewed explicit retry semantics against applications-log matching; recorded JH-038 because log_status() stops at a historical Submitted row and can ignore a later Failed/Blocked retry outcome. |
| 2026-12-12 | Continued Coverage Gate boundary review: recorded JH-039 because log outcomes are matched by incomplete company/title identity (including blank-field wildcards and lossy title normalization), and JH-040 because Markdown escaped pipes are split as column delimiters. |
| 2026-12-12 | Found a report-scope defect: recorded JH-041 because the coverage parser does not exclude the same-format Needs manual review section, causing unresolved review candidates to be counted as matched applications. |
| 2026-12-12 | Completed another evidence-contract check: recorded JH-042 because the gate checks timestamp presence but never parses the ISO date-time fields required by the Apply Skill. |
| 2026-12-12 | Reviewed extra JD-folder accounting: recorded JH-043 because duplicate-folder suppression compares role titles without company or stable vacancy identity, allowing a different employer's same-title vacancy to disappear from coverage. |
| 2026-12-12 | Rechecked trace-audit control flow: unsupported job-ID URLs do not bypass blocked-row checks; they retain no trace start and are classified thin. Removed the proposed JH-044 as a false positive. |
| 2026-12-12 | Rechecked scheduler audit-failure handling: recorded JH-044 because daily-run.sh suppresses a non-zero trace-audit exit and interprets an unavailable audit as triggered=false. |
| 2026-12-12 | Reviewed the audit-triggered retry return path: recorded JH-045 because daily-run.sh discards retry_thin_phase's exit status and subsequently relies only on the weaker outcome-presence coverage gate. |
| 2026-12-12 | Compared trace-audit report parsing with Discovery's section contract: recorded JH-046 because Needs manual review rows enter the trace-audit population and dilute its blocked-rate denominator. |
| 2026-12-12 | User clarified platform isolation: withdrew original JH-047 defect classification; a LinkedIn trust halt must stop LinkedIn only and must not suppress an otherwise-clear Indeed phase. Follow-up is to scope halt records and STOP_RULE by platform. |
| 2026-12-12 | Traced the shared apply-halt file through daily-run.sh and canonical skills: recorded JH-049 because one platform's halt skips the other platform's Apply phase and current STOP_RULE explicitly couples both platforms. |
| 2026-12-12 | Compared the lifetime 'never submit one job twice' rule with the two-source rolling dedupe window: recorded JH-050 because a prior Submitted application can disappear from both lookup sets after one intervening run. |
| 2026-12-12 | Enumerated repository test scripts and scenarios: recorded JH-051 because the only test script has 16 coverage-gate cases and no scheduler phase-isolation or platform-scoped halt regression tests; updated its test scope to preserve the user's previous-run-only audit dedupe policy. |
| 2026-12-12 | Traced the third-party bot-check retry state through Apply Skill and scheduler continuation: recorded JH-052 because pending-retry Blocked entries are explicitly skipped by continuation instructions. |
| 2026-12-12 | Compared no-open dedupe skips with the apply evidence schema and coverage gate: recorded JH-053 because legitimate Skipped outcomes are required to carry an actual-attempt timestamp despite no page being opened. |
| 2026-12-12 | Traced the Needs registration / login report section through Coverage Gate parsing: recorded JH-054 because the section is excluded while its rows remain matched vacancies, and non-JD folders are not covered by the fallback scan. |
| 2026-12-12 | Compared canonical-URL report deduplication with company/title-only artifact folders and Coverage Gate folder lookup: recorded JH-055 because distinct vacancies can collide and ambiguous matches silently select the first folder. |
| 2026-12-12 | Traced the cover-letter JSON schema, check_letter.py and alignment.py against the Apply Skill's exact-vacancy requirement: recorded JH-056 because neither structured identity nor automated JD-to-vacancy binding is enforced. |
| 2026-12-12 | Revalidated JH-057 against the Apply queue: confirmed the instruction conflict and missing same-run exclusion for unapplied mirrored rows; retained end-to-end duplicate-submission reproduction as a regression-test requirement. |
| 2026-12-12 | Inspected daily-run.sh lock acquisition and the separate LinkedIn / Indeed launchd jobs: recorded JH-059 because check-then-write is non-atomic and the EXIT trap can remove a lock without verifying ownership. |
| 2026-12-12 | Compared minute-based run IDs, collision suffix policy, scheduler Discovery / Apply prompts and wrapper folder resolution: recorded JH-060 because Apply hardcodes the unsuffixed path while wrapper helpers independently select a wildcard match. |
| 2026-12-12 | Compared LinkedIn and Indeed Discovery recovery branches: recorded JH-061 because Indeed can continue after a recovered transport error but retains a non-zero source exit code. |
| 2026-12-12 | Audited report readiness handling: recorded JH-062 because both source lifecycles discard wait_for_report failure and can treat an incomplete existing report as zero matches. |
| 2026-12-12 | Traced combined LinkedIn / Indeed source phases against report ownership and Discovery step order: recorded JH-064 because isolated source sessions target the same run artifacts while the wrapper interleaves each source's Apply before the next source's Discovery; runtime overwrite behavior remains unverified. |
| 2026-12-12 | Reclassified JH-065 after the user clarified the operating schedule: Indeed runs once on weekends and is not intended to overlap LinkedIn. The shared-lock rejection is real but conditional, so no queue/redesign is justified unless configured times or run duration create overlap. |
| 2026-12-12 | Reclassified JH-066 after user confirmation: unfinished Apply work is checked and handled manually; the next run keeps the existing job-audit-only previous-run dedupe behavior and does not automatically resume prior Apply work. This is an intentional workflow, not a defect. |
| 2026-12-12 | Reclassified JH-P01 as superseded by JH-064: its combined-run report ownership concern is the same issue; runtime overwrite reproduction remains part of JH-064 only. |
| 2026-12-12 | Reclassified JH-P03 as JH-065 after the user confirmed LinkedIn and Indeed do not overlap in the operating schedule; it is not a current-workflow defect. |
| 2026-12-12 | User explicitly directed removal of all LinkedIn Feed Review / Feed Jobs functionality; JH-A07 and JH-067 now define complete removal rather than repairing the dormant feed workflow. |
| 2026-12-12 | Compared Step 1's `appliedOn` wording with the active previous-run audit / today's application-log sources: recorded JH-072 because the stage reference still implies a legacy field without naming a valid source. |
| 2026-12-12 | Compared generic Step 1 LinkedIn filter checks with config-driven platform mapping: recorded JH-074 because the reference hardcodes `Past 24 hours` and `Full-time` regardless of configured lookback and employment-type subset. |
| 2026-12-12 | Compared title-filter references with the example config and top-level Skill: recorded JH-075 because the stage references consume `jobTitles.excludeWords`, but no active config contract or tracked example defines it. |
| 2026-12-12 | Reviewed the Cover Letter JD-alignment gate: recorded JH-076 because full-stack roles are forced to include React, TypeScript and Node.js in `core_tech` even when the JD does not mention all three, while the same gate rejects ungrounded stack terms. |
| 2026-12-12 | Compared P3 word budgets with the mandatory automated review path: recorded JH-077 because `check_letter.py` enforces only an eight-word minimum for `contribution` and does not enforce the documented language-specific P3 ranges. |
| 2026-12-12 | Compared the P3 company-name rule and batch-check claims with actual validators: recorded JH-078 because neither per-letter validation nor the batch script enforces the required target-company mention, despite the batch docstring claiming it does. |
| 2026-12-12 | Inspected `check_batch.py` failure handling: recorded JH-079 because unreadable JSON files are printed as failures but do not affect the final exit code, and batch mode does not run the per-letter checker. |
| 2026-12-12 | Compared the repository's only test script with the deterministic form, cover-letter and report-publishing pipelines: recorded JH-082 because none of those critical paths has automated fixture coverage. |
| 2026-12-12 | Checked relative links in the plugin documentation against the tracked tree: recorded JH-083 because three plugin links still point to directories moved under `plugins-disabled`. |
| 2026-12-12 | Rechecked PR-only findings against current main: JH-012, JH-014, JH-015, JH-017 and JH-018 are historical PR-diff concerns, not current-main implementation items. |
| 2026-12-12 | Compared report-publisher pruning with the private application-log policy: recorded JH-068 because the publisher's broad Markdown allowlist preserves any existing `reports/applications/*.md` files in the remote repo. |
| 2026-12-12 | Compared Desktop-copy implementation with trace-audit outputs: recorded JH-069 because the recursive copy loop includes non-hidden `audit/trace.json`, `audit/retry.json` and `audit/trace.txt`, beyond the documented report-artifact scope. |
| 2026-12-12 | Traced fields.json contents from Apply form answers to report publishing: recorded JH-070 because applicant-provided values can be copied to the configured report remote without redaction. |
| 2026-12-12 | Compared the mandatory job-audit artifact with previous-run dedupe and scheduler readiness: recorded JH-063 because a present-but-partial merged list is trusted without a completion or integrity check, bypassing the documented report fallback. |
| 2026-12-12 | Compared multi-city deduplication across Discovery, step-2 merge, application-log rules and Cover Letter / Apply: recorded JH-058 because one-location-per-role conflicts with the explicit never-merge-different-cities rule. |
| 2026-12-12 | Compared launchd's Indeed-only phase setting with daily-run.sh post-processing: recorded JH-048 because the intentionally skipped LinkedIn phase is still treated as a missing-report failure, forcing a non-zero overall exit. |
| 2026-12-12 | Rechecked README.de.md's application-history claims against the user-approved rolling dedupe policy: it says `appliedOn` is stored in an index and every later run skips the vacancy, but the current contract uses only the previous job-search run's `job-audit.md` plus existing same-run / same-day checks. Added this explicit contradiction under JH-050; no lifetime index is authorized. |
| 2026-12-12 | Checked the German README schedule FAQ against `job-hunter.config.example.json` and `apply-schedule.sh`: recorded JH-088 because it instructs users to edit the nonexistent `schedule.time` key instead of the source-specific `schedules.*JobSearch.times` arrays. Static documentation/config comparison only. |
| 2026-12-12 | Withdrew JH-086 after checking the official V2 SDK source: `ModelEditor.list()` explicitly includes candidates disabled by earlier transforms, so the plugin READMEs' distinction between `editor.list()` and `ctx.model.list()` is supported. No transform-documentation defect remains; plugin type/runtime validation is still outstanding. |
| 2026-12-12 | Compared README scheduling claims with `apply-schedule.sh`: recorded JH-087 because README.md and README.zh-CN.md describe four sessions as one normal daily run, while launchd installs separate LinkedIn-only and Indeed-only jobs, each running its own Discovery and Apply sessions. Static source comparison only; no launchd runtime test was run. |
| 2026-12-12 | Compared both active-plugin READMEs with the current official OpenCode V2 server-plugin transform contract: recorded JH-086 because they incorrectly claim model transforms do not observe earlier removals and that `editor.list()` always returns the raw model set. Official docs state transforms build on earlier registrations and run in order over the active-provider candidate collection. Static documentation comparison only; no SDK/runtime test was run. |
| 2026-12-12 | Revalidated the scheduler findings against current `main`: JH-048 still runs post-discovery lifecycle code for unselected sources because `run_phase()` returns success without guarding its caller; JH-049 still uses one shared daily halt file and the scheduler / Agent / Discovery / Apply instructions still contain global-stop wording, contrary to the user's platform-isolation requirement; JH-061 / JH-062 control-flow asymmetries remain present. This is a fresh static source confirmation only; no local runtime reproduction or regression fixture execution is claimed. |
| 2026-12-12 | Revalidated report privacy and Cover Letter batch validation against current `main`: JH-068's publisher pruning still permits pre-existing `reports/applications/*.md` to survive; JH-069's Desktop copier still copies all non-hidden run files including trace artifacts; JH-070's publisher still copies unredacted `fields.json`; JH-078's per-letter checks still do not enforce the P3 target-company mention; JH-079's batch result still ignores unreadable JSON and does not invoke per-letter validation. These are static confirmations; remote exposure and fixture outcomes remain unverified. |
| 2026-12-12 | Revalidated Discovery / Cover Letter contracts against current `main`: JH-074's LinkedIn step-1 instructions still hardcode `Past 24 hours` and `Full-time` while the platform reference defines config-driven lookback and employment filters; JH-077's P3 guidance still specifies paragraph word bands that the validators do not enforce (only the overall body limit is checked); JH-078 / JH-079 remain as recorded. This confirms source-level drift, not runtime output behavior. |
| 2026-12-12 | Revalidated additional config / form / Cover Letter findings against current `main`: JH-071's form mapper still routes nationality and citizenship labels through one `nationality` key despite separate config fields; JH-075's Discovery filter reference uses `common.jobTitles.excludeWords` while the tracked example config omits it; JH-076's full-stack alignment gate still requires React, TypeScript and Node.js together; JH-077's P3 word bands remain guidance-only rather than enforced by the validator. These are static contract checks; no form/browser or generated-letter fixtures were executed. |
| 2026-12-12 | Runtime-reproduced JH-079 using an isolated temporary fixture and the exact `check_batch.py` source fetched from current `main`: malformed JSON prints `FAIL unreadable` but exits 0; duplicate P3 input exits 1. The fixture confirms the false-success path without modifying repository runtime code. |
| 2026-12-12 | Ran helper-level JH-062 fixtures against the current-main report parsing expressions: a partial existing report fails `report_ready` but `report_matched` returns 0; an explicit valid zero-match summary passes readiness and returns 0. This confirms the parser ambiguity; the complete zsh scheduler path remains unexecuted. |
| 2026-12-12 | Rechecked current main against the official OpenCode V2 server-plugin reference: the primary Agent still contains Feed re-enable / invocation instructions and both Feed Skills plus feed-review-run.sh remain tracked, so the confirmed Feed-removal decision is not yet reflected in the runtime-facing files; recorded this as remaining JH-067 acceptance work. Inspected auto-model-switch: its V2 entrypoint, model transforms/reload, session model switching and event subscription are documented, but its any-cast probes for session.send/submit/resubmit/retryTurn are not documented, and transcript retrieval is incorrectly attempted through session.get() rather than session.context(); recorded JH-085. Static review only; no SDK type-check or OpenCode runtime test was run. |
| 2026-12-12 | Compared all seven tracked SKILL.md frontmatter blocks with the official Skills discovery/frontmatter/ID rules: each has a description and a path-derived lowercase ID matching its directory. Confirmed the two Feed Skills remain advertised because they are still valid discoverable Skills; disabling their config flags or telling the Agent not to load them does not remove them from OpenCode's registry. No runtime discovery test was run. |
| 2026-12-12 | Rechecked auto-model-switch against the current official V2 server-plugin reference and OpenCode's event schema. Confirmed all four event names used by the plugin are valid; refined JH-085: `session.get()` returns SessionInfo, not transcript messages, and `session.context()` is the documented transcript API. The plugin's `any`-cast send/submit/resubmit/retryTurn probes are not part of SessionContext; the README's next-prompt-only behavior is consistent with documented API behavior. No SDK type-check or runtime test was run. |
| 2026-12-12 | Compared the scheduled `opencode run` invocation with the official CLI reference and current OpenCode CLI source. Confirmed `--agent`, `--model`, `--auto`, `--archived` and `--title`; the current source declares `title: Flag.String("title")`. The run command definition has no timeout option. Installed-version `opencode run --help` and execution checks remain outstanding. |
| 2026-12-12 | Parsed `.opencode/opencode.json` from current main: JSON syntax is valid; it declares only `$schema`, `default_agent`, `experimental` and `plugins`, with the tracked local plugin path and `experimental.todo`. This is syntax verification only, not full JSON Schema validation; JH-P02 remains open. |
| 2026-12-12 | Cross-checked the parsed config's keys against the current published schema: `default_agent`, `plugins`, and `experimental.todo` are defined; the plugin object shape supports required `package` plus object `options`; the local plugin path and options shape are consistent. This is a targeted static property check, not a full JSON Schema validator run. |
| 2026-12-12 | Added mandatory OpenCode conformance audit area A11. Checked current official Config, schema, Agents, Skills, Commands, Instructions and Plugins documentation. Updated JH-P02's fallback description to current official behavior. Initial static check: config schema URL and `experimental.todo` are valid; tracked agent/skill layouts follow documented forms; `default_agent: orchestrator` remains unresolved; active plugin uses the V2 SDK entrypoint but its individual APIs need type/runtime validation. |
| 2026-12-12 | Revalidated JH-A07 against the recursive current-main tree and source files: Feed runner, both Feed Skills/references, config keys, LaunchAgent generation, report-format section, scheduler / Agent / README instructions and report-expiry handling remain tracked. Removal is still outstanding; these are explicit deletion targets, not fixes to retain. Repaired the activity-log newline encoding so entries render as separate Markdown rows. |
| 2026-12-12 | Compared the scanner's required-field detector with the filler inventory: recorded JH-095 because the scanner honors label asterisks / required markers but the filler only checks native and ARIA required attributes, so a visually required empty field may not be reported as unresolved by the filler. Static source comparison; browser fixtures remain outstanding. |
| 2026-12-12 | Duplicate review of the newly added findings found three overlaps: JH-089 duplicates JH-024 (same SELECT index-1 fallback); JH-092 duplicates JH-025 (same first-file-input targeting and page-wide verification); JH-095 duplicates JH-029's scanner/filler requiredness mismatch and overlaps JH-030's unresolved-required reporting. Consolidated the actionable details into JH-024, JH-025, JH-029 and JH-030; retained the old IDs as explicitly withdrawn audit history rather than independent defects. JH-093 remains distinct from JH-021 because it concerns calendar-month arithmetic, not an invented default notice period.
| 2026-12-12 | Continued cross-finding duplicate review across form mapping / requiredness (JH-020, JH-026, JH-029, JH-030, JH-032, JH-071, JH-084), test coverage (JH-022, JH-051, JH-082), scheduler / trace / report integrity (JH-044, JH-045, JH-059–JH-064), privacy and artifact boundaries (JH-068–JH-070), and Cover Letter validation (JH-076–JH-079). No additional exact duplicate was found in these clusters. The findings share adjacent workflows but have distinct failure conditions or affected outputs: phone normalization vs missing phone-country mapping; mapping-rule drift vs absent configured-answer plumbing; requiredness false-negative vs ancestor-text false-positive vs missing-answer blocker omission; separate coverage and trace parsers; distinct trace-audit failure vs retry-result handling; distinct run-path, transport recovery, incomplete report, audit completeness and combined-source ownership defects; separate remote-publisher, Desktop-copy and applicant-data exposure boundaries; and separate alignment, P3 word-budget, company-name and batch-exit checks. JH-022 is a broad test-coverage inventory; JH-051 and JH-082 retain the scheduler and form/cover/report-specific test scopes. JH-059's concurrency acceptance criteria were removed because the user confirmed sequential platform execution; no lock redesign or concurrency test is authorized under the current workflow. This is a static document-level dedupe review, not fresh runtime validation. |
| 2026-12-12 | Continued duplicate review across application evidence / coverage and vacancy identity (JH-033–JH-043, JH-052–JH-058). No exact duplicate was found. Related findings remain separate because they validate different contracts: timestamp presence in the authoritative outcome record (JH-033) versus timestamp syntax (JH-042); inspection timestamp semantics (JH-034) versus no-open skip metadata (JH-053); pre-submit verification retention (JH-035) versus applicant-data publication privacy (JH-070); attempt-entry schema completeness (JH-036) versus timestamp format (JH-042); duplicate report rows (JH-037), incomplete / weak identity matching (JH-039), extra-folder dedupe (JH-043), and per-vacancy folder collision / trace-folder resolution (JH-055); temporary bot-check retry state (JH-052) versus trace-audit remediation retry (JH-045); and cross-source mirrored postings (JH-057) versus multi-city identity policy (JH-058). These findings should share a canonical vacancy-identity contract where appropriate, but their independent acceptance tests must remain. Static cross-finding review only; no new runtime tests were run. |
## 9. Audit activity log
| 2026-12-12 | Expanded JH-097 after rechecking the complete `--dry-run` path: in addition to checkout/reset/clean, it can create the configured cache by cloning, change the cache origin URL, fetch/update remote-tracking refs, and create/remove a lock. The no-change contract therefore covers all local cache and filesystem state, not only tracked/untracked worktree files. Static source confirmation; isolated state-preservation fixture outstanding. |
| 2026-12-12 | Opened independent Draft implementation PRs for the two data-safety findings: [#21](https://github.com/aoda-zhang/Job-hunter/pull/21) isolates the coverage-test fixtures for JH-096; [#22](https://github.com/aoda-zhang/Job-hunter/pull/22) runs expiry previews in a disposable cache for JH-097. Both still require local zsh/runtime validation. |
| 2026-12-12 | Consolidated same-root-cause follow-ups to reduce stacked PRs: #28 now contains the complete JH-068 source/destination privacy fix (supersedes and closes #25); #31 now contains JH-048 / JH-049 scheduler isolation and source selection (supersedes and closes #30). #29 covers JH-079, #32 covers JH-024, and #33 covers JH-061 / JH-062. Runtime zsh and browser tests remain pending. |

| 2026-12-12 | Ran isolated smoke checks for the new JH-079 failure aggregation and JH-024 exact-label helper: malformed/mixed Cover Letter inputs returned non-zero while valid unique inputs passed; exact dropdown selection passed and unmatched labels returned false without a positional retry. These were helper-level local checks, not execution of the complete committed repository suites or browser pipeline. |

| 2026-12-12 | PR #31's scheduler fixture covers LinkedIn-only, Indeed-only, combined-source, both halt directions and persisted same-day halt files. It stubs OpenCode and helper scripts and uses temporary directories; macOS zsh execution remains pending. |

| 2026-12-12 | Rechecked the recursive current-main tree after PR #20: no Feed-named paths or Feed Skill directories remain; the five active Skills are unrelated to Feed. The legacy LaunchAgent cleanup remains a local macOS verification item. |

| 2026-12-12 | Added PR #33 for JH-061 / JH-062: require an explicit complete-report marker before proceeding, keep valid zero-match reports valid, and apply completed-report transport recovery symmetrically to LinkedIn and Indeed. Extended the scheduler fixture with partial-report, zero-match and per-platform transport-recovery cases. The fixture remains unexecuted because this environment has no zsh. |


| 2026-12-12 | Scope-control review: LaunchAgents intentionally invoke LinkedIn and Indeed as separate source-specific runs. No concurrency redesign or additional lock/queue work is authorized. Feed is already removed by merged PR #20; only local confirmation of the one-time legacy LaunchAgent cleanup remains. Do not create more generic test suites where focused PR fixtures already cover the behavior. |

| 2026-12-12 | Added PR #34 for JH-063: `validate-job-audit.py` checks the final run-bound completion marker, per-title table, merged-list row count, counts line, run ID and zero-card case. `daily-run.sh` now requires a valid audit before Apply; Discovery validates previous-run audits before dedupe and distinguishes conditional fallback (`2`) from invalid (`1`). All 10 validator unit cases passed in an isolated Python run. Previous-run dedupe end-to-end proof and macOS scheduler execution remain pending; existing legacy merged lists need manual reconciliation before they can be trusted. |


| 2026-12-12 | Reviewed the existing P3 implementation in PR #14 against its own guidance: the validator leaves the German minimum at 30 words when the A2 P4 sentence is enabled, while the documented range is 25–35. Posted one focused review comment requesting the lower-bound correction and boundary tests; do not create a duplicate P3 validation PR. |


| 2026-12-12 | Reviewed PR #34's job-audit validator against the per-title and merged-list count contract. Requested one direct invariant (`sum(New after dedupe) == unique`) with a mismatch fixture; no additional parser layer is needed. The end-to-end previous-run dedupe proof remains outstanding. |

## 10. OpenCode documentation and runtime conformance (mandatory audit area)
**Requirement:** Job-hunter is primarily operated through OpenCode. All OpenCode-facing files and instructions must conform to the current official OpenCode documentation and the current published configuration schema. A README or skill must not describe unsupported fields, obsolete APIs, incorrect discovery paths, or behavior that differs from the installed OpenCode runtime. Official documentation and schema are the source of truth; third-party guides are not authoritative.
**Official references checked on 2026-12-12:**
- Configuration and schema: https://opencode.ai/docs/config/ and https://opencode.ai/config.json
- Agents: https://opencode.ai/docs/agents
- Skills: https://opencode.ai/docs/skills/
- Commands: https://opencode.ai/docs/commands
- Project instructions / AGENTS.md: https://opencode.ai/docs/instructions
- Plugins and plugin development: https://opencode.ai/docs/plugins and https://opencode.ai/docs/build/plugins
- V1 plugin migration: https://opencode.ai/docs/build/plugins/migrate-v1
**Scope to inspect:**
- `.opencode/opencode.json`: every key and nested value against the official JSON Schema; config precedence, default agent selection, plugin registration and options.
- `.opencode/agents/*.md`: supported frontmatter, valid modes, permissions, default-agent compatibility and agent IDs.
- Every `.opencode/skills/**/SKILL.md`: exact discovery layout, path-derived case-sensitive skill ID, frontmatter, description-based discovery, relative references/scripts and permission availability.
- Commands (if introduced): `.opencode/commands/*.md` or JSON/JSONC `commands`; correct frontmatter/body template and argument placeholders.
- Plugins: supported discovery and registration paths, options delivery, current V2 SDK imports/APIs/events/hooks, lifecycle cleanup, and any V1/deprecated API use.
- All README, skill, reference and scheduler documentation: commands, paths, flags, environment variables and claims must match the actual OpenCode CLI/runtime and the current official docs.
- The Feed removal scope must remove its discoverable Skill directories and references, not leave disabled-but-advertised OpenCode Skills behind.
**Initial source findings:**
- The tracked `.opencode/agents/job-hunter.md` uses documented Markdown agent frontmatter (`description`, `mode: primary`, ordered `permissions`) and the Skills currently use the documented `.opencode/skills/<id>/SKILL.md` layout with descriptions. This is a positive static check, not a runtime discovery test.
- Static frontmatter inspection of all seven tracked SKILL.md files found the documented `name` and `description` fields; their path-derived IDs match their lowercase directory names. The two Feed Skills are also valid, discoverable Skills, which is precisely why JH-067 must delete their directories rather than leave them disabled.
- `.opencode/opencode.json` has the official schema URL and its `experimental.todo` key exists in the current published schema. Do not remove it merely because it is experimental.
- JH-P02 remains open: `default_agent: orchestrator` has no tracked matching primary agent. Under current official docs, an invalid / unavailable default falls back to `build`, then the first visible primary-capable agent. The tracked scheduled runner explicitly selects `job-hunter`, so the interactive default and scheduled entrypoint must be tested separately.
- The active local plugin imports `Plugin` from `@opencode/plugin` and uses the V2 `Plugin.define` shape. Official V2 docs confirm `ctx.model.list()`, `ctx.model.transform()`, `ctx.model.reload()`, `ctx.session.get()`, `ctx.session.switchModel()` and `ctx.event.subscribe()` are documented APIs. However, JH-085 records that the implementation also probes undocumented `ctx.session.send/submit/resubmit/retryTurn` methods through `any` and reads transcript fields from `session.get()` instead of the documented `ctx.session.context()` API. The plugin still requires a type-check against the supported SDK and runtime verification.
- JH-090: the model transform is registered before the initial ranked cache is populated, but the initial cache fill does not reload the model registry; the transform can remain unapplied on startup.
- JH-091: the ranking cache key contains only provider/model IDs even though ranking depends on context, model name, reasoning capability and output limit; metadata-only changes can leave the ranking stale.
- A separate review of model-transform documentation was withdrawn as JH-086 after checking the official SDK: `ModelEditor.list()` includes candidates disabled by earlier transforms, so the plugin READMEs' description of that distinction is supported. The active plugin still requires a type-check and runtime verification.
- The primary Agent still contains explicit Feed re-enable instructions, Feed Skill invocation rules and Feed-only dedupe exceptions; both Feed Skill directories and `feed-review-run.sh` also remain tracked on current main. Both Feed SKILL.md files have descriptions and are under the official discovery path, so they remain discoverable/advertised despite the config saying disabled; an Agent instruction not to load them does not remove the Skills from OpenCode's registry. This directly conflicts with the user's confirmed full-removal decision. These files are included in JH-067's removal scope; do not mark Feed removal complete until the discoverable Skill directories, Agent rules, config, scheduler and scripts are all gone.
- The scheduled wrapper runs `opencode run` from the repository root and uses `--agent`, `--model`, `--auto`, `--archived` and `--title`. Current official CLI source declares `title: Flag.String("title")`, confirming that flag is supported in the current source; the CLI reference still directs users to the installed binary's `opencode run --help` for its complete flag list. The current run command definition has no timeout option. Verify the installed version and execution behavior locally. The wrapper's working-directory setup is explicit (`cd "$REPO"` before launching OpenCode).
- No project-level `AGENTS.md` or `.opencode/commands/` files are currently tracked in the inspected tree. Do not invent a need for either; use the documented mechanism only when the project requires it.
**Acceptance:** Validate the config against the official schema; confirm each Agent and Skill is discovered under its exact ID in a clean project environment; verify the default and explicit scheduled agent separately; type-check / load every active plugin against the supported V2 SDK; execute documented CLI commands in the supported OpenCode version; remove stale OpenCode instructions as part of Feed removal; and reconcile every OpenCode-facing README / Skill statement with actual runtime behavior. Record the OpenCode version used for runtime checks. No conformance item is marked complete solely from Markdown inspection.
