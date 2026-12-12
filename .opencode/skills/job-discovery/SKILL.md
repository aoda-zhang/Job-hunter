---
name: job-discovery
description: Discover vacancies in configured platforms, collect every eligible result card, deduplicate and filter titles, review full job descriptions, and produce this run's report.
---

# Job Discovery

Run locally with the configured browser tools. No backend, database, CLI, CI or source adapters.

**One run = one report file:** `reports/daily/YYYY-MM-DD/YYYY-MM-DD-HHMM/report.md` (`-2` / `-3` on collision). Never append to or rewrite another run's report or write a day total.

## 1. Configuration and run scope

Read the private `job-hunter.config.json`. Never use the example as personal settings; if the private file is missing, stop and tell the user to copy it.

- `sources` defines available platforms and their order; `schedules` determines which platforms run.
- `common.searchTitles` is required and ordered: one query per entry. Stop and ask if empty.
- `common.countries` is required; `common.locations` narrows it when non-empty. Never narrow scope silently.
- `platforms.<name>.search.queryMode` is `titles` (default) or `custom`; there is no prompt mode.
- `common.jobTitles.*` and `technicalKeywords.*` control matching and title filters. The exact gates are defined in `step-2-merge-filter.md` and `step-3-jd-review.md`; do not introduce extra title or stack filters.
- `common.lookbackHours`, work modes, employment types, seniority, dedupe, report language, sorting, publishing and cover-letter settings are read from config by the relevant step/reference.
- `applicant` and `applications` are runtime blocks. `applications.screening.techYears` is for form answers only, never a discovery filter.

### 1.1 Resolve platforms from schedules

Resolve the platform set before opening a browser:

1. `schedules.linkedinJobSearch` runs LinkedIn and any configured source without its own dedicated `<platform>JobSearch` block.
2. `schedules.indeedJobSearch` runs Indeed only.
3. For a manual request, use today's local weekday. A missing or empty `weekdays` means every day; `times` is advisory for a manual run and exact for a scheduled run.
4. A platform not due today is not searched or collected. Record `skipped (not scheduled today)` in the report header and `searchedBySource`.
5. Only an explicit user request naming a platform may run it off-schedule; record the override in `limitations`.
6. Process selected platforms in `sources` order. If none is due, stop and explain.

Schedules decide only which platforms run; they do not change queries, filters, matching or reporting. A single-platform run has no empty section for skipped platforms.

## 2. Prepare once

Before the first platform, read `references/job-index-and-audit.md` and build the previous-run and today's-applied sets exactly as defined there. That file is the single source of truth for deduplication and application-log rules. Do not read or write legacy `reports/job-index.json`.

## 3. Execute the three steps in order

| Step | Read | Output |
|---|---|---|
| 1 · Collect | `references/step-1-collect.md` plus the selected platform reference (`linkedin.md` or `indeed.md`) | Every eligible result card in `<run>/job-audit.md` |
| 2 · Merge and shallow-filter | `references/step-2-merge-filter.md` | One row per vacancy and the rows sent to JD review |
| 3 · JD review | `references/step-3-jd-review.md` | Matched / review / excluded decisions, application-channel evidence and configured cover letters |

Finish collecting every selected source before Step 2. Step 3 opens only rows marked `sent to JD review`, one posting at a time. Never merge, skip or reorder the steps.

## 4. Run-wide constraints

- **One browser tab for the whole discovery run.** Reuse its tab ID for every navigation and browser action. Never open a second tab for a fallback or experiment; close any accidental tab and record `tab hygiene` in `limitations`. Close tabs opened by this run before writing the report.
- A source failure does not stop another selected source. Record the failure in `limitations` and `searchedBySource`, then continue.
- **Primary-platform trust signal:** a CAPTCHA, human verification, unusual activity/traffic, automated-access warning, forced re-login or 2FA on LinkedIn or Indeed stops the entire run immediately. Do not navigate, search, apply or retry. Preserve completed work, tell the user to take over, write `reports/runs/apply-halt-YYYY-MM-DD.json` with time, platform, exact text and URL, and close tabs opened by this run.
- **Third-party trust signal:** the same signal on an employer/ATS page blocks only that vacancy. Close that tab, record `blocked (pending retry): <exact signal>` in its `fields.json` and the applications log, then continue to the next posting. It is an objective blocker, never a `help.json` question. Do not retry during Discovery; `job-apply` owns the retry.
- Never fabricate a listing, JD fact, field value or result. Never guess a private API or bypass access controls.
- Discovery never fills or submits a platform one-click application. Record its channel and leave the modal to `job-apply`.

## 5. Finish and hand off

1. Write this run's report using `references/daily-report-format.md`. Keep `job-audit.md` separate from `report.md`.
2. Record attempted applications in `reports/applications/YYYY-MM-DD.md` and append the Discovery run audit to `reports/runs/YYYY-MM-DD.jsonl`, following `references/job-index-and-audit.md`. Use actual timestamps; never pre-fill `finishedAt`.
3. **Split scheduled run:** when `JOB_HUNTER_PHASE=discovery`, do not load `job-apply`, fill, upload, submit or publish. Finish Discovery artifacts and configured cover letters, then stop. Apply runs in a fresh session.
4. **Apply phase:** when `JOB_HUNTER_PHASE=apply`, do not search or repeat Discovery. This phase is owned by `job-apply`.
5. **Manual single-session run:** when the phase is unset, load `job-apply` only after the report is written.
6. **Publish:** for a split Discovery phase, do not publish; Apply and the wrapper publish after the coverage gate. Otherwise, if `reportRepo` is set, run `.opencode/scripts/report-publish.sh <run-folder> reports/<YYYY-MM-DD>/<YYYY-MM-DD-HHMM>`. Publish only that run's report artifacts; never publish indexes, run logs or application logs. `report-cleanup` owns expiry.
7. **Desktop copy:** the scheduled `daily-run.sh` wrapper copies the run automatically. For a manual run (`JOB_HUNTER_RUN_STAMP` unset), run `.opencode/scripts/copy-report-to-desktop.sh <run-folder>` after the report, apply step and blocked section are complete.
