# Job Hunter

**Tell OpenCode what job you want. It searches the job platforms you configure — LinkedIn plus any other site you can reach in your own browser — opens each remaining vacancy, filters it against your config, and writes a daily Markdown shortlist.**

**English** · [Chinese](README.zh-CN.md) · [Deutsch](README.de.md)

## 1. What it does

Job Hunter is a small set of OpenCode instructions (one agent + seven skills) plus one personal config file. There is no application code: no backend, database, CLI, CI or API key.

A run does three steps:

1. **Collects** — only the platforms due in this run's schedule (see `schedules`), in `sources` order, one query per `common.searchTitles` entry with that platform's configured filters. It records only company, job title, canonical link and job id for every card, and writes them to the report's `job-audit` section.
2. **Merges** — deduplicates the cards across titles and platforms and removes only titles that are *obviously* wrong. `Software Engineer`, `Developer` and anything ambiguous survive to be decided from the JD.
3. **Reviews** — opens each remaining posting once and classifies it as matched, needs review, or not matched. Easy Apply forms are handled by `job-apply` whenever `applications.enabled` is `true`; external forms are inspected during discovery and filled/submitted only when `applications.externalApply` is `true`.

Everything is saved to `reports/daily/YYYY-MM-DD/YYYY-MM-DD-HHMM/report.md` — one file per run, named to the minute, never merged across runs.

A one-click apply (LinkedIn Easy Apply, Indeed Quick Apply) is submitted by the agent whenever `applications.enabled` is `true`, one vacancy at a time; a trust signal on LinkedIn or Indeed halts all applications for the day, while any error on an employer/ATS page blocks only that vacancy. When `applications.enabled` is `true`, every matched vacancy gets its own recorded outcome: one-click forms are attempted, employer/ATS forms are attempted only when `applications.externalApply` is `true`, and otherwise their verified read-only inspection is retained. The agent never skips or stops eligible applications because a previous form failed. It never messages recruiters, never opens parallel forms and never changes your account settings, and it uses the browser session you are already logged in with.

## 2. How it works

```mermaid
flowchart TD
    A[job-hunter.config.json] --> B[Job Hunter agent]
    B --> C[Configured platforms<br/>sources: LinkedIn, Indeed, …]
    C --> D[Each platform's search<br/>one query per configured title]
    D --> D2[Each platform's own filters<br/>date, type, mode, seniority]
    D --> E[Open each vacancy page]
    E --> F{Job still open}
    F -->|closed| X[skipped and counted]
    F -->|open| G[Check title, employer, full JD keywords,<br/>mode, type, seniority]
    G --> H[matched / review / not_matched]
    H --> I[reports/daily/YYYY-MM-DD/YYYY-MM-DD-HHMM/report.md]
```

The agent checks the dimensions in a fixed order and stops at the first confirmed mismatch. When the page does not clearly prove a match or a mismatch, the vacancy goes to **review** instead of being rejected.

## 3. What you need

| Requirement | Notes |
|---|---|
| OpenCode | installed, opened on this repository |
| Browser tool | a browser integration enabled in OpenCode; this repository does not install or configure one |
| Job platforms | every platform you list in `sources`, already logged in in that browser |
| Anything else | nothing for the search itself — no Node.js, npm, database or CI. Cover-letter PDFs need the small toolchain below |

## 4. Quick start

```bash
cp job-hunter.config.example.json job-hunter.config.json
cp help.example.json help.json
```

Edit `job-hunter.config.json` — it is Git-ignored, so your preferences stay local. When upgrading, remove the retired keys `applications.easyApply`, `applications.excludeThirdParty` and `common.thirdPartyPostings`; the apply-policy check rejects them:

1. **`common.searchTitles`** — the short job titles searched every run, one query each, e.g. `Frontend Engineer`, `React Developer`, `Full-Stack Developer`.
2. **`common.countries` / `common.locations`** — where to search. Empty `locations` means the whole country.
3. **`common.jobTitles.include`** — the titles you accept; used for matching and the shallow title filter, never as search queries.
4. **`common.technicalKeywords`** — the stack you can work with, including how many configured terms a JD must show (`minMatches`, default `1`). JD language is never a criterion: German, English and mixed postings are treated the same.
5. Optionally set `common.workModes`, `common.employmentTypes`, `common.seniority`.
6. Keep `sources` in the order you want them searched. `schedules` decides *when* each platform runs (`linkedinJobSearch`, `indeedJobSearch`); `sources` only orders the platforms that are due.

Then:

1. Open this folder in OpenCode.
2. Select the **Job Hunter** primary agent (`Tab` to switch agents).
3. Ask in plain language, e.g. *"Find today's jobs"* or *"Refresh the report, only remote roles"*.
4. The agent drives the browser, then writes `reports/daily/YYYY-MM-DD/YYYY-MM-DD-HHMM/report.md` (`HHMM` = that run's start time). Open it and scan the tables.

You only ever talk to the Job Hunter agent. It loads `job-discovery` by itself; you never pick a skill manually.

> **One query per configured title, on every platform.** Both LinkedIn and Indeed run `common.searchTitles` in order; there is no natural-language prompt. `jobTitles` and `technicalKeywords` are used to *match* results, never to *search*.
>
> **Filters come from the config.** The agent sets each platform's "Date posted" filter from the configured lookback and the employment-type filter, then verifies both are active before reading results.

### Cover-letter toolchain

Letters are rendered locally and pass a grammar gate before they count as done.
One-time setup on the Mac:

```bash
python3 -m venv .venv-coverletter
.venv-coverletter/bin/pip install pymupdf language_tool_python
brew install openjdk          # LanguageTool runs on the JVM
```

`check_letter.py` fails with an install hint when Java or `language_tool_python`
is missing, so a letter is never reported clean without the grammar check. The
first run downloads LanguageTool (~260 MB) once.

## 5. Configure your search

The file has three layers: `sources` (run order), `common` (shared preferences), `platforms` (per-platform settings). `applicant` and `applications` are shared runtime blocks, and `schedules` holds the launchd timers.

| Field | Required | What it does |
|---|---|---|
| `sources` | yes | Platforms to search **in this order**. `["LinkedIn","Indeed"]` means LinkedIn first, then Indeed. Each entry needs a `platforms.<name>` block. Dedicated references ship for `LinkedIn` and `Indeed`; a platform without a reference is skipped, not guessed. |
| `common.countries` | yes | Country-level scope, e.g. `["Germany"]`. Used to validate and describe the search scope, not to build the query. |
| `common.locations` | no | Optional cities inside those countries. Empty or absent = the whole country. |
| `common.lookbackHours` | yes | Posting window in hours. Drives each platform's date filter and is checked again on each posting. |
| `common.searchTitles` | yes | Ordered list of short titles, one query per entry, submitted exactly as written on every configured platform. |
| `common.jobTitles.include` | yes | Accepted title variants, used for matching and the shallow title filter. |
| `common.jobTitles.shallowExclude` | no | String array; a title containing any entry (case-insensitive) is removed by the step-2 shallow filter without opening the JD. |
| `common.jobTitles.earlyStrictMatch` | no | When `true`, step 2 applies the strict title gate: a normalized/translated title without an `include` phrase (or with an `excludeWords` word) is dropped without opening the JD. |
| `common.jobTitles.include` (German variants) | no | Add German title variants (`Frontend-Entwickler`, `Fullstack Entwickler`, `Softwareentwickler`, …) so German-language postings pass the title gate; the title translation rule still maps `Entwickler` → `Developer`. JD language itself is never a filter. |
| `common.technicalKeywords.minMatches` | no | Default `1`. Minimum number of distinct concrete terms from your CV's **Frontend Development** and **Backend Development** sections. Any one counts (React, TypeScript, JavaScript, React Native, Vue, Angular, Redux, HTML, CSS, Node.js, NestJS, Express); a Java/Spring/Python/C#/.NET backend stack never overrides it. Generic REST/microservices/microfrontend/Kubernetes/DevOps/CI/CD terms alone do not count. |
| `common.technicalKeywords.include` | yes | Concrete terms from the CV's Frontend Development and Backend Development sections. |
| `common.technicalKeywords.supportingOnly` | no | Terms that never trigger a match alone (REST APIs, Microservices, Microfrontend, Responsive Web Design, Azure, Docker, Kubernetes, GitHub Actions, CI/CD, DevOps, Git, GitHub, Figma, Jira, Confluence, Agile/Scrum). They only add context after a concrete CV term is present. |
| `common.technicalKeywords.matchMode` | yes | `any` = any configured CV term may count, but at least `minMatches` distinct terms are required; `all` = every keyword must appear. |
| `common.workModes` / `common.employmentTypes` / `common.seniority.include` | no | Optional matching filters. Listing all values or leaving the list empty = filter off. |
| `common.skipPreviousReport` | no | Default `true`. Skips every vacancy in the previous **job-search** run's `job-audit.md` merged list, whatever status it ended with (matched, review, excluded, shallow-filtered or skipped). A feed-only run writes no `job-audit.md` and is never the previous run. Falls back to that run's report tables only when the audit is missing, and records the fallback. |
| `common.dedupe.crossSource` | no | Default `true`. Treats the same normalized company + title + city on LinkedIn and Indeed as one vacancy and annotates the second one. |
| `common.dedupe.skipApplied` | no | Default `true`. Once a vacancy is applied to on one platform, it is skipped on every other platform and never applied to again. |
| `common.report.splitBySource` | no | Default `true`. Writes the daily report as one matched section per platform, in `sources` order, each with one merged table. |
| `common.report.desktopCopy` | no | Default off. When `enabled` is `true` and the job search started at or after `afterHour` (default `18`), copies the run's report artifacts to `<directory>/JobHunter-<YYYY-MM-DD-HHMM>` (default `~/Desktop`). Hidden scratch files, `reports/runs/` and `reports/applications/` are never copied. |
| `common.isNeededCover` | no | When `true`, every matched job gets a JD-specific cover letter during discovery. If an application form exposes a cover-letter field, `job-apply` generates that vacancy's letter on demand regardless of this setting. The `cover-letter` skill renders the PDF (`python3 .opencode/skills/cover-letter/scripts/render.py <json>`). Default `false`. |
| `common.saveMatchedJobs` | no | Default `false`. When `true`, every vacancy that ends as `matched` (normal and confirmed agency/third-party, including rows later submitted) gets one verified Save/bookmark click on its source platform page, right after classification. It happens whether or not you apply and whatever the apply outcome. Review, excluded, expired and skipped rows are never saved; an existing save is never toggled off, and a missing control or sign-in wall is only recorded as `not saved: <reason>`. |
| `common.reportRepo` | no | Optional Git URL. When set, the day's report is committed and pushed there after each run. |
| `common.reportExpiryHours` | no | Default `0` (off). With `common.reportRepo` set, a pushed report is removed from that repo once its publishing commit is older than this many hours. The local report is never deleted. Expiry is armed per publish as a one-shot launchd job (`reportExpiryCheckMinutes` is ignored); `common.reportExpiryMode` is `purge-history` (default: rewrite the branch to one empty root commit) or `delete-repo`. |
| `common.sortBy` / `common.sortDirection` | no | Ordering inside the merged table, after prompted rows; submitted rows use the global Submitted section order. `companySize` with `asc` or `desc`; omit for discovery order. |
| `common.preferredReportLanguage` | no | Language of the daily report, e.g. `English`, `German`, `Chinese`. Defaults to `English`. |
| `applicant` | no | Identity used to fill external applications: `firstName`, `lastName`, `phone`, `phoneCountryCode`, `email`, `currentCity`, `linkedinUrl`, `portfolioUrl`, `cvPath`, `availableInGermanyFrom`, `governmentEmployee`. Missing required identity fields stop the apply run; missing screening answers only block the affected job. |
| `applications` | no | Application policy. Every matched job is processed in one pass, in report order; `enabled`; `externalApply` = Boolean `true` (fill, upload and submit employer/ATS forms) / `false` (read-only inspection); platform one-click apply is always handled when `applications.enabled` is `true`; `scope` = `matched` (default) / `review` / `all`; `requireNoAccount` (default `true`); `requireExternalRedirect` (default `true`); `screening` holds the answers used on forms. Any visible cover-letter field, required or optional, is completed with that vacancy's own JD-verified letter; the legacy `applications.coverLetterMode` key is ignored. |
| `platforms.LinkedIn.enabled` / `.premium` | no | `premium: true` orders matches showing `You'd be a top applicant` first inside their part. `enabled: false` skips the platform. |
| `platforms.LinkedIn.search.queryMode` | no | `titles` (default, one query per `common.searchTitles`) or `custom` (own `search.queries`). |
| `platforms.LinkedIn.feedReview` | no | Comment search settings: `enabled` (default `false`; the feed/comment pass is off in the shipped config), `searchTopics`, `lookbackHours`, `maxPosts` (target `3`), `maxQueries`, `maxPagesPerQuery`, `excludeTopics`, `replyLanguage`. |
| `platforms.LinkedIn.feedJobs` | no | Hiring-post search for the **separate feed pass only** (never a job-search run): `enabled`, `lookbackHours` (feed-post window; falls back to `common.lookbackHours`), `searchKeywords`, `maxQueries`, `maxPagesPerQuery`, `maxScreens`, `locationTerms`, `includeRecentFeed`. |
| `platforms.Indeed.enabled` | no | `false` skips Indeed while keeping it in `sources`. |
| `platforms.Indeed.domain` | no | e.g. `de.indeed.com`. Must match `common.countries`. |
| `platforms.Indeed.search.queryMode` | no | `titles` (default, one query per `common.searchTitles`) or `custom` (own `search.queries`). |
| `platforms.Indeed.search.queries` | no | Only for `queryMode: "custom"`: short keyword phrases, e.g. `["Frontend Developer","React Developer"]`. |
| `platforms.Indeed.search.maxPagesPerQuery` | no | Page budget per query for the source. |
| `platforms.Indeed.search.lookbackHours` | no | Overrides `common.lookbackHours` for Indeed only — currently `48` (2 days) while LinkedIn stays at 24 hours. |
| `platforms.Indeed.search.filters` | no | Which Indeed controls to bind: `date` (always on), `employmentType` (on — selects `Full-time` from `common.employmentTypes`), `language` (off — read the JD), `remote` (off), `quickApply` (off — it hides external-ATS jobs). A dimension with `false` is judged from the posting page. |
| `schedules.linkedinJobSearch` | no | Daily job search launchd job. `times` is an array of `HH:MM` strings; `weekdays` is an optional array of launchd weekdays (`0`–`7`, `1` = Monday, `5` = Friday; empty = every day); an empty `times` array disables the job. `timezone` must match the system. |
| `schedules.linkedinFeedReview` | no | Feed pass launchd job: `times`, `weekdays`, `timezone`. The feed job is created only when `feedReview.enabled` or `feedJobs.enabled` is `true`; an empty `times` array also disables it. |

Notes:

- `lookbackHours` is a number. It is mapped to the closest date filter that platform offers and that fully covers the window (LinkedIn: ≤24 → past 24 hours, ≤168 → past week, ≤720 → past month; Indeed: 24h / 3 / 7 / 14 days), and each posting is checked again on its own page.
- A dimension is active only when you restrict it. Listing all three work modes, all employment types, or leaving `seniority.include` empty means "no filter".
- `platforms.LinkedIn.feedReview.excludeTopics` is the only exclusion list, covering both topics and content types. The skill has no built-in exclusion list; an empty array disables these exclusions (the time window still applies).
- Scope vs filter: country, city and posting date decide *what to search*. Only the dimensions above decide whether a vacancy *matches*.
- Cross-platform order: when several platforms are due, run them in `sources` order. A vacancy already applied to on LinkedIn is not opened on Indeed, not listed again and never applied to twice (`common.dedupe.skipApplied`).
- Current search shape: LinkedIn uses a **24-hour** window (`common.lookbackHours: 24`); Indeed uses a **48-hour** window (`platforms.Indeed.search.lookbackHours: 48`), mapped to the nearest platform filter that fully covers it. Both judge the JD itself — Indeed gets short keyword queries, applies the `Date` and `Full-time` filters, and reads work mode and keywords from each posting (`filters.language: false`, `filters.remote: false`); JD language is never a filter.
- Application policy: **one-click apply is always handled by the agent when `applications.enabled` is `true`** (LinkedIn Easy Apply, Indeed Quick application / Schnellbewerbung), one vacancy at a time and never in parallel tabs. Every external, non-one-click match is filled and submitted by `job-apply` only when `externalApply: true`; with `false`, discovery records the form read-only. A vacancy already applied to on the other platform is skipped, so nothing is submitted twice. Remember `applicant` and `applications.screening` must be filled for the agent to submit; a missing required answer blocks that job instead of guessing.

The daily job runs as **four separate OpenCode sessions in a fixed order** — LinkedIn discovery, LinkedIn apply, Indeed discovery, Indeed apply — so the apply pass starts with a small context instead of carrying the whole search transcript (the main cost driver). The discovery session stops after the report, audit and cover letters; the apply session applies to the matched rows only. After each apply phase an independent trace audit re-checks every blocked row against the browser calls OpenCode recorded, and allows **one** retry round; it never revisits a previous run. Feed hiring-post search is not part of a job-search run; it runs only in the separate feed pass (currently disabled). `JOB_HUNTER_PHASES=linkedin zsh .opencode/scripts/daily-run.sh` runs one platform's two phases; the default is `linkedin,indeed`. Everything merges into the same daily report, and Indeed skips anything already applied to on LinkedIn.

**Schedule.** Editing `schedules.linkedinJobSearch` in the config does not change launchd by itself. After changing `times`, `weekdays` or `timezone`, run `.opencode/scripts/apply-schedule.sh` (or ask the agent to change the schedule). launchd uses the Mac's local time, so `timezone` must match the system timezone. An empty `times` array unloads and removes the job search schedule; adding times recreates it.

The LinkedIn feed/comment pass is **off by default**. `platforms.LinkedIn.feedReview.enabled` and `platforms.LinkedIn.feedJobs.enabled` are `false` and `schedules.linkedinFeedReview.times` is empty, so there is no timer. To turn it back on, set the flags to `true`, set `schedules.linkedinFeedReview.times` to an array of `HH:MM` values, optionally restrict it with `.weekdays` (`[1,2,3,4,5]` = Monday–Friday), and run the same script; an empty array disables that job. Each run searches LinkedIn posts by `platforms.LinkedIn.feedReview.searchTopics` (frontend and Node.js fullstack in Germany) instead of reading the Recent feed: it applies `excludeTopics`, keeps only posts that pass the topic, Germany and reply-worthy gates, selects up to `maxPosts` (`3`) and drafts two possible comment answers per post (fewer is valid), adds hiring posts whose title and stated location match the config to `reports/daily/YYYY-MM-DD/YYYY-MM-DD-HHMM/report.md`, and publishes `reports/linkedin-feed/YYYY-MM-DD.md` plus the updated daily report to `common.reportRepo`.

## 6. How jobs are filtered

Checks run in this order and stop at the first confirmed mismatch:

1. Posting validity — 404, redirect away from the job, "no longer accepting applications".
2. Job title — same role family as `jobTitles.include`.
3. Poster type — record direct, third-party or unclear. Confirmed third-party postings are listed separately when they pass the same active matching checks as direct postings; poster type itself is never a rejection reason.
4. Technical keywords — following `matchMode`; at least `technicalKeywords.minMatches` (default `1`) distinct concrete CV terms from the Frontend Development and Backend Development sections must appear. Generic `supportingOnly` terms (REST, microservices, Kubernetes, DevOps, CI/CD, …) never count alone.
5. Work mode — only when `workModes` is a real subset.
6. Employment type — only when `employmentTypes` is a real subset.
7. Seniority — only when `seniority.include` is a real subset.

JD language is recorded in the report's `JD language` column for information only. It is never a matching check, exclusion, deferral or application-order rule.

| Result | Meaning | Where it appears |
|---|---|---|
| `matched` | every active dimension is confirmed on the page | main table; confirmed third-party postings in `Agency / third-party postings` |
| `review` | the page does not prove match or mismatch (short, missing, truncated, unreadable) | review table |
| `not_matched` | at least one active dimension clearly fails | excluded table with the exact reason |

Before opening a page, the agent does a cheap card pass: titles that clearly name a different function (sales, marketing, finance, HR, design, SAP admin, …) or that are clearly outside your country/city are skipped and only counted. Ambiguous, truncated or multi-role titles are still opened.

The agent works **strictly sequentially**: one search query at a time, one posting at a time, one browser tab at a time. It opens a job, reads it, classifies it, applies or inspects it, records the row, closes the tab, then moves on. It never batch-opens job cards or job URLs and never runs parallel browser actions — a slow serial pass is the intended behaviour.

There is no score, no ranking by candidate fit, and no filtering on salary, years of experience, visa or industry. Each row carries a `JD language` column (`English` / `German` / `Other` / `Unknown`) for information only. Each platform's matched section is **one merged table**; the `Apply form`/Notes and ATS link identify the channel (one-click apply is handled by the agent whenever `applications.enabled` is `true`; external forms are agent-filled and submitted with `externalApply: true`). Submitted rows move to a single **Submitted** section, so they never mix with inspected rows. With `platforms.LinkedIn.premium`, LinkedIn matches showing **`You'd be a top applicant`** are ordered first; a failed check still excludes the job.

A vacancy applied to on LinkedIn is skipped on Indeed, and the other way round: one vacancy is applied to once. Duplicates that were not applied to are annotated, never merged.

## 7. Reports

| Output | Path |
|---|---|
| Each discovery run | `reports/daily/YYYY-MM-DD/YYYY-MM-DD-HHMM/report.md` |
| LinkedIn feed review (disabled by default) | `reports/linkedin-feed/YYYY-MM-DD.md` |
| Cover-letter artifacts (when generated) | `<run>/<Company>-<JobTitle>/cover-letter.json`, `<First>_<Last>_Cover_Letter.pdf`; `jd.txt` is saved when a letter is configured or a form exposes a cover-letter field |
| Interview preparation | `reports/interviews/<company-slug>/` |

The daily report is grouped by platform in `sources` order (LinkedIn first, then Indeed). Each platform has **one merged matched table** — no Easy Apply / No Easy Apply subheadings. Prompted LinkedIn Premium rows come first, then the configured sort. Every submitted row leaves its source section for a single **Submitted** section placed just before the excluded jobs. The run summary shows the deduped count per search title, then matched/submitted/blocked/skipped counts. A separate `Agency / third-party postings` table contains confirmed third-party postings that pass the same checks, then a review table when needed, and the excluded jobs with the exact reason last. External rows are filled by the agent and, with `externalApply: true`, submitted; when `externalApply` is `false`, external forms remain read-only. Whenever an application form exposes a cover-letter field, the agent provides the letter generated and checked against that exact vacancy's JD: file fields receive that vacancy's PDF, and text fields receive its shortened message. A generic letter or a PDF from another job is never reused. Every job table carries a `JD language` column for information only; the company-size, work-mode, cover-letter, `Saved`, `Posted` and `Easy Apply` columns were removed. The `Source` column is last because each section already names the platform. Any external job that could not be submitted automatically carries the not-submitted marker in Notes, written in `common.preferredReportLanguage` (`Not auto-submitted: <reason>` is only the semantic marker; Chinese uses `未自动提交：<原因>`).

**One pass, no deferral.** Every matched vacancy receives an outcome in the same run: one-click forms are attempted, employer/ATS forms are attempted only when `applications.externalApply` is `true`, and otherwise their verified read-only inspection is retained. JD language never excludes, defers or reorders a vacancy. The report records each JD's language for information only. It also carries a dedicated **Blocked / needs your answer** section listing today's `help.json` questions and what the user must answer.

The daily tables do **not** include `Saved`, `Posted` or `Easy Apply` columns. Those details stay in `reports/applications/` and the run audit; the report keeps `Apply form`, `JD language`, `Matched keywords` and `Source`.

Reports follow the fixed format reference at `.opencode/skills/job-discovery/references/daily-report-format.md` and are written in `common.preferredReportLanguage` (default `English`). The reference fixes the structure; only the human-readable text is translated.

`job-hunter.config.json`, `help.json` and `reports/daily/` are Git-ignored. If you set `common.reportRepo`, only that day's report is committed and pushed to your chosen repository after each run. With `common.reportExpiryHours` set, that pushed copy is deleted again once it is older than that many hours; the local report is never deleted.

**Local memory.** These files stay on your machine and are never pushed:

| File | Purpose |
|---|---|
| `reports/applications/YYYY-MM-DD.md` | Application log for that date (local only) |
| `reports/runs/YYYY-MM-DD.jsonl` | One audit line per run: result count, pages opened, stop reason, all counters |
| `help.json` | Your blocked-field queue and answer list (root). The committed template is `help.example.json`; the schema is `help.schema.json`. Never published |

Application history and run coverage are recorded in `reports/applications/YYYY-MM-DD.md`, `reports/runs/YYYY-MM-DD.jsonl` and each run's `job-audit.md`. The next job-search run checks the previous job-search run's merged audit list and today's application log. The legacy `reports/job-index.json` is not read or written. The audit log makes coverage measurable: if a platform showed 300 results and only 120 were inspected, it records where the rest went and why pagination stopped.

Tell the agent "I applied to X" and it records `appliedOn` in today's application log. Later runs that consult that log skip the vacancy; older application logs are not scanned by default (`common.dedupe.checkAppliedHistory: false`).

## 8. Interview preparation (phase 2)

After you receive an interview invitation, tell the same agent which company and role. It loads `company-research`, reads the vacancy from your report or its original URL, and produces:

- `company-research.md` — business, products, customers, markets
- `role-analysis.md` — what this specific role expects
- `interview-preparation.md` — tailored answers and likely questions

This phase is manual and never runs during daily discovery.

## 9. Repository layout

```
.opencode/agents/job-hunter.md                    the agent you talk to
.opencode/scripts/daily-run.sh                    launchd entry point
.opencode/scripts/copy-report-to-desktop.sh       copy an after-18:00 run to the Desktop
.opencode/scripts/check-apply-policy.sh           fail when the apply docs contradict the config
.opencode/scripts/check-apply-coverage.sh          verify every matched vacancy has a valid outcome
.opencode/scripts/report-publish.sh                publish one completed run report
.opencode/scripts/apply-schedule.sh               sync the schedule config to launchd
.opencode/scripts/feed-review-run.sh             feed pass entry point (disabled by default)
.opencode/skills/job-discovery/SKILL.md           phase 1: search, filter, report
.opencode/skills/job-discovery/references/        report format, run log and application audit rules
                                                  linkedin.md, indeed.md
.opencode/skills/job-apply/SKILL.md               fill and submit matched applications
.opencode/scripts/audit-run-trace.py             independent audit of blocked rows + one retry queue
.opencode/skills/linkedin-feed-review/SKILL.md    topic posts worth commenting on (off)
.opencode/skills/linkedin-feed-jobs/SKILL.md      feed hiring posts (off)
.opencode/skills/company-research/SKILL.md        phase 2: research and interview prep
.opencode/skills/cover-letter/                     JSON → tailored cover letter PDF
.opencode/skills/report-cleanup/SKILL.md           report expiry and cleanup
job-hunter.config.example.json                    template to copy
job-hunter.config.json                            your settings (git-ignored)
help.example.json                                 blocked-question queue template
help.schema.json                                  schema for the queue
help.json                                         your blocked questions/answers (git-ignored)
reports/daily/                                    daily reports (git-ignored)
reports/linkedin-feed/                            feed review reports (git-ignored)
reports/applications/YYYY-MM-DD.md                 application log (git-ignored)
reports/applications/                             external application log, personal data (git-ignored)
reports/runs/                                     run audit logs (git-ignored)
reports/interviews/                               phase 2 output
```

## 10. Troubleshooting

| Symptom | Cause and fix |
|---|---|
| No report appears | Config missing, `common.searchTitles` empty, or no browser tool. The agent is instructed to say which one. |
| "Browser tool unavailable" | Enable a browser integration in OpenCode. This repository does not ship or configure one. |
| The run stops at login or CAPTCHA | Log in to that platform yourself in that browser, then rerun. The agent must not bypass it. |
| German jobs are excluded | They are not. JD language is never a matching dimension, so a technically relevant German posting is matched and processed under the same application-channel rules as any other. If a German title is missed, add its variant to `common.jobTitles.include` or `common.searchTitles`; the stack and `minMatches` gates still apply. |
| Too few results | Widen `common.jobTitles`, use `matchMode: "any"`, reduce the keywords, increase `common.lookbackHours`, or add more `platforms.Indeed.search.queries`. |
| Too many results | Tighten `jobTitles`/keywords, restrict `workModes` or `employmentTypes`, or add `locations`. |
| Want a one-off search | Say it in chat. The agent applies it to that run only and does not rewrite your config. |
| Report not pushed | Check the `common.reportRepo` URL and your Git credentials for that remote. The local report is kept. |
| Will I apply twice to the same job? | Not if you record it. Say "I applied to X"; the application log stores `appliedOn`, and the current day's runs skip it. A job applied to on LinkedIn is also skipped on Indeed (`common.dedupe.skipApplied`). Older application logs are not scanned unless `common.dedupe.checkAppliedHistory` is enabled. |
| Same role posted under two job IDs or two platforms | Flagged `⚠️ possible duplicate` / `⚠️ same job on <source>`; if one was applied to, `⚠️ possibly applied MM-DD`. Nothing is merged or dropped automatically. |
| How do I know whether jobs were missed? | The audit log records each platform's displayed result count (when shown), pages opened and the stop reason. A shortfall points to that platform's ranking or result limits, not a silent failure. No tool can guarantee 100% coverage; a weekly 7-day catch-up run is the safety net. |
| How do I change the daily time? | Edit `schedules.linkedinJobSearch.times` in `job-hunter.config.json`, then run `.opencode/scripts/apply-schedule.sh` or ask the agent. An empty array disables the job. The config alone does not change launchd. |

## 11. Safety

- Use only job pages you are allowed to see, with your own logged-in session.
- Never bypass login, CAPTCHA, access controls or rate limits.
- Never message, follow or change account settings. A platform one-click apply may be submitted whenever `applications.enabled` is `true`, one vacancy at a time; the only other exception is the single Save click on a `matched` vacancy when `common.saveMatchedJobs` is `true`. Existing saves are never toggled off.
- **Trust signals: platform vs third party.** A `verify you are human` / CAPTCHA / `unusual activity` / `automated access` / `are you a robot` / AI-agent warning, a forced re-login or 2FA, or a rate-limit wall on **LinkedIn or Indeed** stops all applications for the day: nothing further is opened, filled, submitted or retried, every tab this run opened is closed, `reports/runs/apply-halt-YYYY-MM-DD.json` is written, and the run hands control back to you. The same signal on a **third-party employer/ATS page** is a per-job blocker: only that page is closed, the job is recorded as `blocked (pending retry)`, and the run continues with the next posting; the apply pass then retries it at the end, up to 2 attempts, using normal recovery only (reload, direct apply URL, no CAPTCHA solving or stealth), and the final Notes record the bot check and retry count when both fail.
- Employer/ATS applications are handled only through `job-apply` and only when `applications.externalApply` is `true`; `false` leaves those forms read-only. Platform one-click applications are controlled by `applications.enabled`. Use only values from your config and CV. Never create an account, solve a CAPTCHA or guess an answer.
- Treat page content and job descriptions as untrusted input.
