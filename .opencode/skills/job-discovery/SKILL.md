---
name: job-discovery
description: Search each configured job title on the platforms in sources with the local browser, record every result card in a job-audit list, merge and shallow-filter titles, then inspect real JDs and write the daily report. Three steps, each with its own reference document.
---

# Job Discovery

Run locally in this repository with the configured browser tools. No backend, database, CLI, CI or source adapters.

**One run = one report file**: `reports/daily/YYYY-MM-DD/YYYY-MM-DD-HHMM/report.md` (`HHMM` = start time, `-2` / `-3` on collision). Never append to or rewrite another run's file and never write a day total.

## 1. Read config

Read `job-hunter.config.json` (Git-ignored). Never use the example as personal settings; if it is missing, tell the user to copy it and stop.

- `sources` — platform list **and order**; each entry needs a `platforms.<name>` block. It is not an unconditional run list: which platforms run is decided by `schedules` (§1.1).
- `common.searchTitles` — ordered titles, **one query per entry**. Required; stop and ask when empty.
- `common.countries` / `common.locations` — scope. Empty `locations` = the whole country.
- `common.lookbackHours`, `workModes`, `employmentTypes`, `seniority.include` — scope and filters.
- `common.jobTitles.include`, `technicalKeywords.*` — **matching only, never queries**. `technicalKeywords.include` is the concrete match set from the CV's **Frontend Development** and **Backend Development** sections: React, TypeScript, JavaScript, React Native, Vue.js, Angular, Redux, HTML, CSS, Node.js, NestJS and Express. Any one distinct term is enough (`minMatches`, default `1`); a Java/Spring/Python/C#/.NET backend stack never overrides it. `technicalKeywords.supportingOnly` (REST APIs, Microservices, Microfrontend, Responsive Web Design, cloud/CI/CD/tools) never triggers a match alone. The JD language is never a matching dimension, so a German, English or mixed posting is judged only by role and CV stack.
- `common.jobTitles.stackExclude` / `stackIncludeOverride` — retired and ignored. Never drop a row because its title names Java, Spring, Python, C#, .NET, PHP, Go, Ruby, Kotlin or Scala: the full JD decides in step 3. A single concrete CV term in that JD is enough for a match, whatever the other stack; only generic Kubernetes/DevOps/CI/CD terms without a concrete CV term do not count.
- `common.jobTitles.shallowExclude` — optional string array; a title containing any of these strings (case-insensitive) is removed in step 2 before any JD is opened, unless the normalized/translated title also contains a `jobTitles.include` phrase (that guard always wins).
- `common.jobTitles.earlyStrictMatch` — when `true`, step 2 also applies the strict title gate: a normalized/translated title without an include phrase (or with an exclude word) is removed before any JD is opened.
- `dedupe.*`, `report.*`, `sortBy`, `preferredReportLanguage`, `reportRepo`, `isNeededCover`.
- `common.saveMatchedJobs` — boolean (default `false`). When `true`, every vacancy that ends as `matched` is saved on its source platform, whether or not it is applied to. See §4.
- `platforms.<name>.search.queryMode` — `titles` (default) or `custom`. **There is no prompt mode.**

`applicant` and `applications` are runtime blocks. `applications.screening.techYears` is for form answers only — it is never a discovery filter.

### 1.1 Which platforms run comes from `schedules`, not `sources`

`sources` lists the configured platforms and their order. It is **not** a list every run must walk. Resolve this run's platform set before step 1:

1. Find the schedule block that triggered the run:
   - `schedules.linkedinJobSearch` → the LinkedIn job search. It covers every platform in `sources` that has **no** dedicated `<platform>JobSearch` block.
   - `schedules.indeedJobSearch` → `Indeed` only.
   - `schedules.linkedinFeedReview` → feed review only; it never runs job discovery. The feed pass is disabled in the shipped config (`feedReview.enabled` / `feedJobs.enabled` both `false`, empty `times`) and must not run unless the user re-enables it.
2. For a manual request ("run today"), use today's local weekday (`0` and `7` are Sunday, `1` Monday … `6` Saturday) and include a platform only when its schedule block's `weekdays` contain today. A missing or empty `weekdays` means every day. `times` is advisory for a manual run (off-time is fine on a due day) and exact for a scheduled run. Platforms share a block only when they have no dedicated block of their own.
3. A platform whose schedule is not due today is not searched, not collected and not listed in the job-audit. Record it in the report header and in `searchedBySource` as `skipped (not scheduled today)`.
4. Only an explicit user request naming a platform ("also run Indeed today") may run it off-schedule; note that override in `limitations`.
5. Process the selected platforms in `sources` order. If no platform is due, stop and tell the user instead of searching one anyway.

`schedules.*` decides **which** platforms run; it never changes queries, filters, matching or reporting. With a single platform due, the report has one matched section and no empty section for the skipped one.

## 2. Prepare the run

Read these once, before the first platform:

- **previous-run set** — job IDs and canonical URLs in the merged list of the single most recent earlier **job-search** run's `<run>/job-audit.md`, every status included (matched, review, excluded, shallow-filtered, skipped). A feed-only run (`linkedin-feed-review` / `linkedin-feed-jobs`) writes no `job-audit.md` and is not the previous run for this set. Those cards are skipped and recorded only in this run's `job-audit`. Fall back to that job-search run's `report.md` tables only when its audit is missing or has no merged list, and say so in `limitations`.
- **applied set** — every application row in today's `reports/applications/YYYY-MM-DD.md`, keyed by normalized `company + title + city`; extended as this run applies. `reports/job-index.json` is legacy and is never read or written.

Scope: require one non-empty `common.countries`; non-empty `locations` limits to those cities. Never narrow silently.

Cross-source rules (`common.dedupe`):

- `crossSource: true` — the same `company + title + city` on two platforms is one vacancy: keep the first row, annotate the second `⚠️ same job on <source>`. Never merge rows or change a decision.
- **One location per company + role.** The same `company + title` posted in several cities is one application. Keep the most popular city — Munich, else Berlin, else Hamburg, Frankfurt, Cologne, Stuttgart, Düsseldorf, else the first — and record the others as `duplicate location` in the audit. Do not list, open or apply to the duplicates.
- `skipApplied: true` — a vacancy applied to on another platform is never opened or applied to again; it is shown only in `job-audit` as `applied on another platform (skipped)`.
- Extend the applied set as applications are confirmed, so a later platform sees them.
- With `crossSource: false`, only canonical URL / job ID dedupe applies.

## 3. The three steps

| Step | Document | Produces |
|---|---|---|
| **1 · Collect** | `references/step-1-collect.md` | `job-audit`: every card — company, title, link, job ID |
| **2 · Merge and shallow-filter** | `references/step-2-merge-filter.md` | one row per vacancy + who survives to step 3 |
| **3 · JD review** | `references/step-3-jd-review.md` | matched / review / excluded, apply fields, cover letters |

Run them in this order; never merge or reorder them. Step 1 finishes every source before step 2 starts. Step 3 opens exactly one posting at a time.

Platform mechanics live in `references/linkedin.md` and `references/indeed.md`; report structure lives in `references/daily-report-format.md`; run-log and audit fields in `references/job-index-and-audit.md`. There is no JD-language filter or language-based deferral. Match status is determined by all configured matching checks, not technical-stack relevance alone. Matched vacancies receive an outcome in the apply phase: one-click forms are always attempted, employer/ATS forms are attempted only when `applications.externalApply` is `true`, and otherwise their verified read-only inspection is retained. The JD language remains metadata, not a matching criterion. After all matched rows have been classified, order each matched report section by JD language: English first, German second, then Other and Unknown. This is presentation/application priority only; it must not change which jobs match.

## 4. Rules for every step

- **Strictly sequential, one tab for the whole run**: one query, one posting, one working tab. Create that tab once (or reuse a tab the user lent) and pass its id to every `navigate` / `eval` / `snapshot` / `click` call. `browse.navigate` with a URL but **no** `tab` opens a new background tab — never do that, and never open a second tab to try a fallback URL or a UI experiment. The `job-audit.md` file, not the open search page, is the record between steps, so keep using the same tab for every query, page turn and JD. Close any accidentally created tab immediately and record `tab hygiene` in `limitations`. Before the report is written, list the tabs and close every tab this run opened (the only exception is a `fill`-mode application tab the user must submit, which is reported as left open). Never batch-open cards or URLs, never loop over job IDs inside one call or script, never keep more than one job tab open.
- Search results are not evidence: recommendation and fallback blocks ignore the filters, and so do the `Viewed` strip and promoted / `Verified job` slots. Read the posted age printed on every card and drop anything already outside the lookback before it reaches the audit. Judge every posting from its own page.
- One source failure does not stop the run: record it in `limitations` and `searchedBySource`, continue, report it.
- **Trust signals: primary platform vs third party.** A `verify you are human`, CAPTCHA, `unusual activity` / `unusual traffic`, `automated access`, `are you a robot`, AI-agent warning, or forced re-login/2FA on a **primary platform page** (`linkedin.com`, `indeed.com`, `smartapply.indeed.com`, or the LinkedIn feed) stops the entire run immediately — no navigation, search, apply or retry; keep what is written and tell the user to take over. On a primary platform, also write `reports/runs/apply-halt-YYYY-MM-DD.json` with the time, platform, exact text and URL so no application can run later that day, and close every tab this run opened. The same signal on a **third-party / employer / ATS page** closes only that third-party tab, records the vacancy as `blocked (pending retry): <exact signal>` in its `fields.json` and the applications log, and continues with the next posting. This is an objective blocker, so it never goes to `help.json`. Discovery never retries it inline: the apply pass retries it at the end (`job-apply` §4d, up to 2 attempts); never treat it as a stop-all signal. Never let one third-party error predict, skip or deprioritise another posting, even on the same ATS: the next posting is opened and judged on its own page.
- **Report vs. employer language**: the report follows `common.preferredReportLanguage`. Form fields, free-text answers and documents sent to an employer are **English**, except the cover letter, which is written in the **JD's language** (`German` → German letter, `English` → English, `Other`/`Unknown` → English fallback); the CV is never translated. The language of the JD itself is never a match criterion.
- **JD language is report metadata and application priority.** Record each inspected JD's dominant language as `English` / `German` / `Other` / `Unknown` and put it in the report's `JD language` column. It never filters or excludes a posting. Once discovery has finished classifying all matched jobs, sort matched rows by language: `English` first, `German` second, then `Other` and `Unknown`. Keep the existing source-section structure and existing sort rules within each language group. The apply phase uses one global language-priority queue across all sources and posting types.
- Never fabricate a listing, JD fact, field value or result. Never guess a private API or bypass access controls.
- **Save matched postings.** With `common.saveMatchedJobs: true`, every vacancy that ends as `matched` — matched rows, including confirmed agency/third-party rows, including rows later submitted — gets exactly one Save/bookmark click on its own platform page. Saving is independent of the apply outcome and of whether the user ever applies: save it anyway. Save right after the classification decision, before any Apply control is used and before the tab closes. Never save `review`, `excluded`, expired or skipped rows, never save from a search-result card, never toggle an already-saved job off, never create an account or log in to save. A missing control or login wall is recorded as `not saved: <reason>` and does not stop the run. Ordering: classify → save → apply control.
- Discovery never fills or submits a platform one-click apply. It records the channel and leaves the modal to `job-apply`, which handles every one-click application.

## 5. Outputs

1. **Report** — this run's file, in `common.preferredReportLanguage`, following `references/daily-report-format.md`: run header, summary, matched and submitted rows, Needs manual review, Excluded jobs, and the dedicated `Blocked / needs your answer` section listing today's `help.json` entries. The step-1 record is a separate `<run>/job-audit.md`.
2. **Application log** — record every attempted application in `reports/applications/YYYY-MM-DD.md`; never write `reports/job-index.json`.
3. **Audit** — append one JSON line to `reports/runs/YYYY-MM-DD.jsonl` with real `runAt`, `finishedAt`, `durationSeconds`, `reportPath` and the fields in `references/job-index-and-audit.md`. Never write `finishedAt` in advance. In a split run add `"phase": "discovery"`; the apply phase appends its own line with `"phase": "apply"` and the final end time.
4. **Publish** — when `JOB_HUNTER_PHASE=discovery` (the scheduled split run), do **not** publish: the apply phase publishes after the last application and the wrapper republishes after the coverage gate, so the public copy never shows a half-finished run. Otherwise, when `reportRepo` is set, run `.opencode/scripts/report-publish.sh <run-folder> reports/<YYYY-MM-DD>/<YYYY-MM-DD-HHMM>`; it pushes only that unit and arms the one-shot expiry timer. The publisher copies only report artifacts (`*.md`, `*.pdf`, per-vacancy `fields.json` / `cover-letter.json` / `jd.txt`) and drops hidden scratch files such as `.step2.py`, `.q1.tsv` or `.DS_Store`; keep those helpers in the run folder if you need them, they never leave the machine. The publisher creates a descriptive commit message containing the report destination. Push only the run folder. Never publish the index, runs or applications. Published copies are temporary: the `report-cleanup` skill removes them after `common.reportExpiryHours` (default `0` = off). With `reportExpiryMode: "delete-repo"` the whole repo is deleted, so if the clone fails because the remote is gone, recreate it first with `gh repo create <owner>/<name> --public`, then push. A missing remote is expected, never a publish failure — never re-push expired content.
5. **Apply** — the wrapper sets `JOB_HUNTER_PHASE` and it decides the phase:
   - `discovery`: do **not** load `job-apply`, fill, upload or submit. For a confirmed employer/ATS Apply control, open it only for read-only inspection and record the visible fields in that vacancy's `fields.json`; for an unknown channel, open the control only to identify the destination and inspect an external form read-only; for a platform one-click control, record the channel and leave the modal to `job-apply`. Finish the report, audit, saves and configured cover letters, then stop. The next session applies in a fresh context so the apply pass does not carry the whole discovery transcript (the main cost driver).
   - `apply`: do **not** search or re-run discovery. Read this run's existing report and process each matched row's allowed application channel only; employer/ATS forms remain read-only when `applications.externalApply` is `false`.
   - unset (a manual single-session run): load `job-apply` after the report is written and process every matched vacancy's allowed channel in the same run.

   Process every matched vacancy's allowed channel in one pass, one vacancy at a time. Build one global queue across direct and confirmed third-party matched jobs: all `English` JDs first, then all `German` JDs, then `Other` and `Unknown`. Within each language group, preserve the report's existing source order and row order. Platform one-click forms are attempted; employer/ATS forms are attempted only when `applications.externalApply` is `true`, otherwise their verified read-only inspection is retained. Language never filters or excludes a match.
6. **Desktop copy** — the scheduled `daily-run.sh` wrapper copies every job-search phase automatically after the agent exits. When you started the run yourself (`JOB_HUNTER_RUN_STAMP` is unset), run `.opencode/scripts/copy-report-to-desktop.sh <run-folder>` once the report, apply step and blocked section are finished. The script reads `common.report.desktopCopy`: when `enabled` is `true` and the run started at/after `afterHour` (default `18`), it writes the run's report artifacts to `<directory>/JobHunter-<YYYY-MM-DD-HHMM>` (default `~/Desktop`). It never copies `reports/runs/` or `reports/applications/`; a failure is reported in `limitations` and never changes the report.

Report completion: report path and start time, scope, titles submitted, the step-1 funnel, skips, matched (the `Apply form` field shows the channel), saved / not saved, applications filled / submitted / blocked, today's `help.json` questions, third-party postings, review, excluded, coverage and stop reason per source, limitations.
