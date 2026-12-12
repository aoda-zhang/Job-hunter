# Daily report format

Format baseline for `reports/daily/`. Read before writing or updating a report. This file wins on structure; the skill wins on matching logic.

## 1. File and language

- **One folder per run**: `reports/daily/YYYY-MM-DD/YYYY-MM-DD-HHMM/`, containing `report.md` plus one folder per appliable vacancy (`<Company>-<JobTitle>/`). `HHMM` is the run's local start time (24h, `Asia/Shanghai` unless configured otherwise). A run starting 21:01 writes `reports/daily/2026-11-20/2026-11-20-2101/report.md`.
- Every matched vacancy with an apply control gets `<run>/<Company>-<JobTitle>/fields.json` with the inspected form fields and apply-channel evidence.
- Save `jd.txt` whenever `common.isNeededCover` is `true` or a form exposes a cover-letter field; it contains the complete About the job text used to ground the letter. Add `cover-letter.json` and `<First>_<Last>_Cover_Letter.pdf` when the letter is generated.

```json
{
  "first_name": "<configured first name>",
  "last_name": "<configured last name>",
  "email": "<configured email>",
  "phone": "<configured phone>",
  "city": "<configured city>",
  "salary_expectation": "",
  "note": "apply DONE",
  "verification": {
    "phone": "pass",
    "identity": "pass",
    "dates": "pass",
    "answers": "pass",
    "files": "pass",
    "form": "pass"
  }
}
```

- The file is a flat object: one key per field the application requires, value = the answer to fill. Key = the form label in `snake_case`, value = the configured answer, or `""` when the answer is unknown, unconfigured or unanswered (never `null`, never invented).
- In addition to the form-field answers, the file carries reserved workflow metadata: `note`, `applyNote`, `verification`, `applyStatus`, `applyForm`, `applyType`, `applyChannel`, `applyUrl`, `applyInspectedAt`, `applyAttemptedAt`, `attempts`, `attemptEvidence`, `coverLetterField`, `coverLetterDraft`, `coverLetterRender` and `coverLetterRequired`. `note` is `apply DONE` when this run submitted the application automatically, otherwise `blocked: <concrete blocker>` or `not applied: <reason>`. `verification` is the mandatory post-fill check from `job-apply` §4c: `pass` or `fail: <what>` for `phone`, `identity`, `dates`, `answers`, `files`, `form`. It is written after the form is filled and before Submit; a missing or failed verification means no submission.
- No candidate-independent vacancy identity fields (`jobId`, company name or published title) belong in this file; the folder name identifies the vacancy. Apply-routing and workflow evidence such as `applyType`, `applyChannel`, `applyUrl`, `applyForm`, `applyInspectedAt` and `applyAttemptedAt` is allowed because `job-apply` and the coverage gate use it to route or audit the form.
- Easy Apply: record only the label during discovery and let `job-apply` fill one modal at a time — **discovery never fills or submits it**.
- Folder name = company + published job title, spaces → hyphens, umlauts transliterated (`ä`→`ae`, `ö`→`oe`, `ü`→`ue`, `ß`→`ss`) and gender markers dropped: `AboutYou-Senior-TypeScript-Developer`, `Wolt-Senior-Software-Engineer`. Never use ids or dates in the name.
The folder exists for every matched row that has an apply control. One-click forms are handled by `job-apply`; external forms are inspected read-only during discovery and are filled/submitted only when `applications.externalApply` is true. Confirmed third-party rows follow the same process as direct postings.
- `report.md` never contains field tables; its `Apply form` cell carries only the short status.
- Two runs that start in the same minute: append `-2`, `-3`, … (`2026-11-20-2101-2/`). Never merge them.
- A second run on the same day gets its own new folder. **Never merge across runs, never append today's results to an earlier run's folder, and never rewrite an earlier run's report.**
- The same run keeps one folder: a later step of that run (`job-apply`) edits the files the run created, not "today's report". Feed hiring posts are written only by the separate feed pass, never by `job-discovery`.
- Create the directories when missing.
- Deduplicate inside a run's report by canonical URL; without one, use `source + company + title + location` and flag a possible duplicate.
- Keep `runs/` and `reports/applications/` out of the report and out of `common.reportRepo`. Run folders (report plus per-job `fields.json`, `cover-letter.json`, `jd.txt` and the PDF) are published. `report-publish.sh` copies only `*.md`, `*.pdf`, `fields.json`, `cover-letter.json` and per-vacancy `jd.txt`, so hidden scratch helpers (`.step2.py`, `.q1.tsv`, `.DS_Store`, JSON/TSV dumps) are never pushed.

Write human-readable text in `common.preferredReportLanguage`; fall back to English when absent or unsupported.

**This applies to the report only.** It never changes what an employer receives: application fields, free-text answers and uploaded documents are written in **English**, and the cover letter follows the **JD's language** (German JD → German letter, English JD → English letter, `Other`/`Unknown` → English).

Translate: title, headings, table headers, labels, status values, relative times, and every Notes annotation marker — `Not auto-submitted:` becomes e.g. `未自动提交：` (Chinese) and `Third party:` becomes e.g. `代招：` (Chinese). The English forms in this file are semantic markers, never literals in a non-English report.

Do not translate: company names, job titles, technical terms, URLs, `YYYY-MM-DD` / `MM-DD`, field names, `You'd be a top applicant`, and the stable `JD language` values `English` / `German` / `Other` / `Unknown`.

Use tables. Do not paste full JDs. Do not add scores, rankings, recommendations or candidate-fit judgments.

## 2. Section order

```markdown
# Daily Job Findings — YYYY-MM-DD HH:MM
```

Translate `Daily Job Findings`; keep ` — YYYY-MM-DD HH:MM` (the run's start time, minute precision).

- Run header (mandatory, short): run id, time range, sources processed in this run, scope
- Run summary
- Matched jobs — one section per source, in `sources` order (LinkedIn first, then Indeed)
- `Agency / third-party postings` — only with confirmed third-party postings that passed every other check
- Feed-sourced jobs — only with matching feed hiring posts
- `Submitted` — only when at least one application was submitted
- `Blocked / needs your answer` — an independent section listing today's `help.json` questions, written even when no job table exists
- Exception note — only on failure

`report.md` includes matched and submitted vacancies, Needs manual review, and Excluded jobs. `job-audit.md` remains the complete evidence trail for every merged card and its final status/reason.

A normal run has the run header, the summary and the matched sections. Never write an empty section or "None". The step-1 record **and every exclusion reason** live in `job-audit.md` next to the report.

Apply-form field tables never go in the report. They are written per vacancy to `<run>/<Company>-<JobTitle>/fields.json`; the report's `Apply form` cell carries only the short status.

### 2.1 Run header

Keep it to four lines. Everything else belongs in `job-audit.md` or the run audit JSONL, never in `report.md`.

```markdown
# Daily Job Findings — 2026-11-20 21:01

- Run: `2026-11-20-2101`
- Time: 21:01–21:51 (Asia/Shanghai)
- Sources: LinkedIn · Indeed
- Scope: Germany (all cities)
```

- `Run` is the run id. `Time` is start–end in local time with minutes; never write a planned or estimated end time.
- `Sources` lists only the platforms processed in this run. `Scope` is the country plus the city limit when configured; otherwise `all cities`.
- Do **not** put search titles, JD-language counts, platform-filter details, apply-dedupe results, saved counts, apply/retry-pass summaries, file paths or limitation notes in the header. They live in `job-audit.md` and `reports/runs/YYYY-MM-DD.jsonl`. The summary table and job rows carry the counts that matter.
- The report header links to `job-audit.md` only when the format asks for it elsewhere; do not add a separate path block.

When `common.report.splitBySource` is `false`, section 3 is a single matched section with one merged table and the same columns; everything else is unchanged.

Apply the evidence rules (section 10) and cross-day rules (section 11) to the report.

### 2.2 job-audit is a separate file

Mandatory in every run, but written to `<run>/job-audit.md`, never into `report.md`. It sits next to `report.md` and is not linked from the short header. It is the evidence that step 1 saw the whole result set; it is **not** a match list and never carries JD-derived fields.

**Per-title table** — one row per configured search title, in config order:

```markdown
| Search title | Results | Pages | Cards | New after dedupe |
|---|---|---|---|---|
| JavaScript Developer | 100 | 4 | 100 | 100 |
| Full-Stack Developer | 224 | 9 | 224 | 128 |
```

- `Results`: the count the platform displayed, verbatim (e.g. `99+ results`); write `not shown` when absent.
- `New after dedupe`: cards from this title that no earlier title in the run had already returned.

**Merged list** — one row per unique vacancy from step 1, after merging titles and sources:

```markdown
| # | Company | Title | Link | Search titles | Status / reason |
|---|---|---|---|---|---|
| 1 | go-e | Frontend Engineer (m/f/x) | [Open](https://www.linkedin.com/jobs/view/4492956185/) | JavaScript Developer | sent to JD review |
| 2 | ABOUT YOU | Senior Frontend Engineer (all genders) | [Open](https://www.linkedin.com/jobs/view/4492575758/) | JavaScript Developer · Full-Stack Developer | sent to JD review |
| 3 | adesso SE | Trainee SAP Software Developer (all genders) | [Open](https://www.linkedin.com/jobs/view/4467504321/) | JavaScript Developer | removed by shallow filter |
```

- `Status / reason` is the final state after step 3, written in the report language, e.g. `标题不符合`, `第二层过滤：sap`, `早期严格匹配：标题不含配置职位`, `技术栈不符（命中 0）`, `未命中 CV 技术点（仅 REST/微服务/K8s/DevOps）`, `匹配（Easy Apply）`, `匹配（外部投递）`, `需复核：工作模式未标注`, `上次已记录（跳过）`. Every row of the merged list gets exactly one final status.
- `Search titles`: every search title that returned this vacancy, separated by ` · `.
- `Link`: canonical URL, always `[Open](url)`.
- `removed by shallow filter` requires an obviously wrong title (other function, or a `jobTitles.excludeWords` word). `Software Engineer`, `Developer`, `Engineer` and anything ambiguous **must** be `sent to JD review`.
- Sort the merged list by company, then title; `#` restarts at 1.
- A vacancy that reaches the matched/review/excluded tables appears here too — this table is the audit trail, not a duplicate of the results.

**Counts line** directly under the title tables:

```markdown
This run: 2 search titles · 324 cards · 228 unique · 18 removed by shallow filter · 210 sent to JD review
```

Translate headings and status values into `common.preferredReportLanguage`; keep company, title and URL unchanged.

## 3. Run summary

Two short tables only. No funnel counts, saved counts, review counts, paths or per-source columns; those stay in `job-audit.md` and the run audit JSONL.

### 3.1 每个搜索词（去重后）

One row per `common.searchTitles` entry actually submitted in this run, in config order. `去重后新增` is exactly the per-title **New after dedupe** value from `<run>/job-audit.md`; it means cards not already seen by an earlier title or the previous-run set.

```markdown
| 搜索词 | 去重后新增 |
|---|---|
| JavaScript Developer | N |
| Full-Stack Developer | N |
| Frontend Developer | N |
```

After the table, write one line: `唯一职位合计：N。` Use the merged unique count from `job-audit.md`. If the config changed after the run, keep the titles this run actually submitted, not the current config.

### 3.2 结果

```markdown
| 指标 | 数量 |
|---|---|
| 匹配 | N |
| 已提交 | N |
| 受阻 | N |
| 跳过 | N |
```

- `匹配` includes confirmed third-party rows. `已提交` = confirmed submissions. `受阻` = rows whose Apply form is blocked. `跳过` = rows skipped by policy or dedupe.
- Add a `失败` row only when at least one application failed. Do not add zero rows.
- Translate labels into `common.preferredReportLanguage`; keep numbers numeric.

## 4. Matched jobs

Do not group rows by city. Put the page location in the `City` column. Confirmed third-party postings go to section 5, not this table.

### 4.1 Source sections

When `common.report.splitBySource` is `true` (default):

```markdown
## LinkedIn jobs
## Indeed jobs
```

- One section per source that has at least one matched row, in `sources` order (LinkedIn first, then Indeed).
- Translate the heading in `common.preferredReportLanguage`; keep the platform name as configured.
- `#` restarts at 1 in every source section; the per-source row total drives that section's table.
- Do not write an empty source section.
- With `splitBySource: false`, write a single `## Matched jobs` section and number continuously.

### 4.2 One merged table

Write every matched job of the source section in **one table**. Never split it into `Easy Apply` / `No Easy Apply` subheadings or parts. The `Apply form`, `Notes` and ATS link identify the channel; presentation never creates, removes or reclassifies a match. Submitted rows leave this table for the global `Submitted` section (4.3).

- One-click rows are filled and submitted by `job-apply` one at a time.
- External rows are inspected read-only during discovery and recorded in `fields.json`. `job-apply` fills/submits them only when `applications.externalApply` is `true`; when it is `false`, it records `Inspected` and does not reopen the form. For an actual attempt, unanswered required fields/questions go to `help.json`; objective blockers (login, CAPTCHA, geo-block, unavailable, infrastructure, upload) stay in the job's Apply form/Notes and the applications log.
- An `Unknown` row is allowed only with `external redirect not verified` in Notes.

Ordering:

- Primary order: JD language — `English` first, `German` second, then `Other`, then `Unknown`.
- Within each language group, put top-applicant rows first.
- Prefix top-applicant rows' Notes with `Top applicant` when the platform marks them.
- Then follow `common.sortBy` (currently `companySize`) and `common.sortDirection` (`asc` default).
- Compare the lower bound: `11-50` → 11, `10001+` → 10001, `9,000` → 9000.
- Ties keep discovery order. Unknown `common.sortBy` keeps discovery order.
- `#` restarts at 1 per source section and runs continuously through the one table; there are no part totals or part denominators.
- Do not sort across sources: `sources` order always wins.

Columns:

```markdown
| # | Company | Notes | Apply form | Link | Business | Title | City | JD language | Matched keywords | Source |
|---|---|---|---|---|---|---|---|---|---|---|
```

| Column | Rule |
|---|---|
| # | Sequential in final display order |
| Company | Company on the page; if poster ≠ employer, put the poster here and the employer in Notes |
| Notes | Verifiable facts only: stack, level, contract, poster/employer mismatch, conflicts; ≤ about 90 characters; no fit language. **Write the whole cell in the report language.** **Email option:** when the JD explicitly says to apply by email, put `可直接邮件申请：<email>（<what to send>）` in the Notes (translated to the report language), e.g. `可直接邮件申请：hr@simpl.de（附 CV、项目说明和岗位匹配说明）`. This is informational; it does not change the apply status. Every row that was not submitted — an external row or a one-click row the agent handled — ends with the not-submitted marker in the report language (`Not auto-submitted: <reason>` is the marker only; Chinese: `未自动提交：<原因>`), naming the concrete cause: login or account creation, a required field the config cannot answer, rejected value, CAPTCHA, expired posting, browser/relay failure, or a policy skip |
| Apply form | `Inspected` (fields in the vacancy folder's `fields.json`), `Blocked` (the form really cannot be completed: missing required answer, login, CAPTCHA, upload restriction), `Skipped: <reason>` (a concrete policy or channel limitation, such as account creation required or an unconfirmed destination), `Unconfirmed` (a submit was clicked but no confirmation page appeared), `Submitted`, or `Not external` |
| Link | `[Open](canonical URL)` actually visited in this run |
| Business (localized heading in other report languages) | One short phrase, only when the JD explicitly states the company's product, market or industry, e.g. `B2B logistics SaaS`; `Not stated` when absent; never infer from the company name, domain or another page; ≤ about 40 characters |
| Title | As published, including `(m/f/d)` and `(all genders)`; replace `|` with `·` |
| City | Page location as published; `Not specified` when absent; keep multiple cities in the page's order separated by ` · `; never infer or normalize to a configured city |
| JD language | Dominant language of the description: `English`, `German`, `Other` or `Unknown`. Never a filter or exclusion. It is the primary display and application-priority key: English, then German, then Other, then Unknown |
| Matched keywords | Only configured terms actually in the JD, comma-separated |
| Source | Platform name from `sources`; add the domain when ambiguous. Always the last column: the section heading already names the platform |

Put location conflicts in Notes. Employment type is a filter, not a column; put relevant evidence in Notes. The JD language is report information in the `JD language` column: never a filter, never an exclusion, never a deferral. Never infer it from the company or location — read it from the description.

### 4.3 `Submitted`

A single top-level section, always immediately before the excluded table (section order 8). Only write it when at least one matched application was submitted.

```markdown
## Submitted

| # | Company | Notes | Apply form | Link | Business | Title | City | JD language | Matched keywords | Source |
|---|---|---|---|---|---|---|---|---|---|---|

- Heading: `Submitted` (translated in the report language).
- Only matched rows whose application was submitted (`applyStatus: "submitted"` / `appliedOn` set, `Apply form` = `Submitted`); excluded, review and feed rows never appear here.
- Same columns as Matched jobs. Number `#` from 1 across the whole section.
- Order by `sources` order first (LinkedIn, then Indeed), then `common.sortBy`/`common.sortDirection`; ties keep the order they had in the matched table.
- When an application is submitted, move the row out of its source section into this section and renumber the source section's `#`.
- These rows still count as matched in the run summary and in cross-day dedupe.

## 5. Agency / third-party postings

Only with at least one confirmed third-party posting that passed every active check. Never write an empty section.

- Heading: `Agency / third-party postings` (translated in the report language).
- Same columns, evidence rules, keyword matching and ordering as Matched jobs; one merged table, no Easy Apply / No Easy Apply subheadings. A submitted row leaves this section for the global `Submitted` section. Number `#` from 1 inside this section.
- Rows from different sources keep `sources` order within each language group. Apply the same language-first ordering as Matched jobs: English, German, Other, Unknown.
- Confirmed third-party postings always appear in this section; there is no configuration to exclude them or merge them into the direct-posting table.
- Confirm the poster is a staffing firm, headhunter, agency or platform posting for a client. "Clearly" means the JD states the relation; unclear goes to review.
- `Company`: the posting company (the agency or platform). Notes start with `Third party: <client>` or `Third party: client not stated` (translated in the report language, e.g. Chinese `代招：<客户>` / `代招：未注明客户`), then one verifiable fact.
- `Business`: the client employer's product, market or industry when the JD states it; `Not stated` otherwise.
- Gate: a third-party posting must match every active filter exactly like a direct posting. A confirmed mismatch in title, keywords, work mode, employment type or seniority goes to Excluded with that reason, never here. An `unknown` on any active filter goes to Needs manual review, never here.
- Never infer full-time, on-site/hybrid or a seniority level from the poster type; read it from the posting. JD language is never a gate.
- These rows count as matched in the summary, cross-day repeats and possible-duplicate checks.

## 6. Feed-sourced jobs

Only with at least one matching feed hiring post. Never write an empty section. `job-discovery` must preserve this section.

- Only confirmed matches; non-matching hiring posts appear nowhere.
- Following status is irrelevant.
- Role and location are mandatory; conflicting stack, mode, employment type or seniority goes in Notes, never a drop. The post's language is never a drop reason.
- Never infer company, role or location.

```markdown
| # | Company | Notes | Link | Title | Location | Matched keywords | Source |
|---|---|---|---|---|---|---|---|
| 1 | Example GmbH | From feed; hiring manager post | [Open](URL) | Senior Frontend Engineer | Berlin | Hybrid | 2h ago | React, TypeScript | LinkedIn Feed |
```

- `Source`: `LinkedIn Feed`.
- `Matched keywords`: configured terms named; `None matched` when a stack is named but no term matches; `Not stated` when no stack.
- `Notes`: start with `From feed`, then one verifiable fact.
- `Link`: copied permalink or `Link unavailable`.
- Deduplicate against matched, review and existing feed rows. One job = one section.
- Renumber `#` after merging.

## 6b. Needs registration / login

A dedicated section for vacancies whose only remaining obstacle is a portal account: registration, sign-in, SSO, or an email verification link. They are separated from ordinary blockers so the user can clear the account once and unlock every vacancy on that portal.

```markdown
## Needs registration / login

| # | Company | Portal | What is needed | Link | Title | City | Source |
|---|---|---|---|---|---|---|---|
| 1 | Munich Re | SuccessFactors (career55.sapsf.eu) | Create account + confirm email | [Open](url) | AI Engineer Intern | Not specified | LinkedIn |
```

- Write it only when at least one such vacancy exists; never write an empty section.
- `Portal` names the ATS and host. `What is needed` is one of `Create account`, `Confirm email link`, `Sign in`, `SSO (Google/LinkedIn)`, or a combination — the concrete action, not a generic "login".
- These rows still carry `applyStatus: blocked` and full evidence in their `fields.json`; the section is a work list for the user, not a different outcome.
- A vacancy whose account the agent created successfully but which then failed on another step belongs in the ordinary blocked table, not here.
- Translation: translate the heading, the intro line and every column header into `common.preferredReportLanguage`; keep portal and ATS names as-is.

## 7. Needs manual review

Only with entries. Use the matched table. In Notes, name the unknown check (title / keywords / work mode / employment type) and the concrete reason (JD did not load, too short, truncated, field not exposed). Group rows by source in `sources` order, then order them as in Matched jobs; start top-applicant rows' Notes with `Top applicant`. An unknown check never becomes a match or an exclusion. Review rows are never saved.

## 8. Excluded jobs

Always the last job table.

```markdown
| # | Company | Exclusion reason | Link | Title | City | Source |
|---|---|---|---|---|---|---|
```

- `City`: page location; translate `Not specified` into the report language.
- `Exclusion reason`: name the dimension (title / keywords / work mode / employment type / seniority / poster type) plus one short evidence fragment. **Write the whole reason in `common.preferredReportLanguage`** — dimension name and evidence prefix included; the quoted JD evidence may stay in its original language. JD language is never an exclusion reason.
- Poster type is never an exclusion reason. Third-party postings are judged on the same active matching dimensions as direct postings.
- Group similar reasons. Do not paste long JD passages.
- Duplicate relationships may be noted; never double-count.
- A top-applicant job that failed a check lists only the failed dimension.
- Cards skipped before opening never appear here. That includes cards dropped at collection for being outside the lookback: they stay in `job-audit.md` as `dropped: outside lookback` and are never an exclusion row.
- `Link` is mandatory: `[Open](URL)` for the page opened in this run.
- Never use excluded URLs as a cross-day dedup key.

## 9. Blocked / needs your answer

An independent section for the user, not a job table. It lists **question blockers only** — the fields/answers the user must provide. Objective blockers (login, registration, CAPTCHA, geo-block, expired, unavailable, infrastructure, missing document/upload) never appear here; they stay in the job row's Apply form/Notes and the applications log. Write the section in every run with at least one open `help.json` question; translate its heading, the intro line and all column headers into `common.preferredReportLanguage`.

```markdown
## Blocked / needs your answer

Open questions are in [`help.json`](../../../../help.json). N open.

| ID | Question | Why it blocks | What is needed |
|---|---|---|---|
| b-055 | Postal address: street, house number, postcode, city | `applications.screening.postalAddress` is empty | Answer the address in `help.json` (then the next run retries) |
| b-056 | Desired weekly hours | `applications.screening.weeklyHours` is empty | Answer the weekly hours in `help.json` |
```

- Source: read `help.json` at the repository root and take every `open` `kind: "field"` entry. The queue is global: there is no date, company or role filter. Never invent a question and never list an entry twice.
- `Question`: the exact `field` label. Every `help.json` entry has a non-empty `field`; there is no `kind` column because the section is question-only.
- `Why it blocks`: the `reason`, shortened to one verifiable sentence.
- `What is needed`: the concrete action — `Answer the question in help.json` or `Retry next run`. A `fixed` entry may be listed as `Resolved`.
- Keep the same ids as `help.json` (`b-NNN`); never renumber or reuse them.
- Never copy applicant values, emails, phone numbers, addresses or uploaded file contents into this section.
- When there is no open field question, omit the section entirely — never write "None".
- `job-discovery` reads the root `help.json` before writing the report and fills this section with open questions; `job-apply` rebuilds it after its last field blocker so the section always matches the file.

## 10. Exception note

Only on a failed, interrupted or largely unusable run; always at the end. Cover what happened, how many rows it affected, and where it stopped. Maximum 3 lines. Never list routine parameters.

## 11. Evidence and consistency

- Use only facts visible on the page or verified in the browser.
- Mark `matched` only when every active dimension is confirmed. `matched` includes confirmed third-party rows listed in `Agency / third-party postings`.
- A confirmed third-party posting appears once: in `Agency / third-party postings` when every other check passes, otherwise in the excluded table. Never both.
- Write `Not specified` for missing fields; never infer location, mode, type, date or company business.
- Keep URLs exactly as found; never assemble one.
- One job appears at most once in a report; a match and an exclusion never both count.
- Feed jobs use post text only; never open external links to verify.
- Feed jobs match on role + location only; other dimensions never exclude.
- A non-matching feed hiring post appears nowhere, including the excluded table.
- A feed job appears only in the feed section; do not duplicate a matched or review row.
- The top-applicant marker is ordering metadata only; it never creates or removes a job.
- Never output candidate-fit, salary or visa judgments.

## 12. Previous-run dedupe

A report is a single run's snapshot. The skip source is the **single most recent earlier run** (same day or previous day, whichever is newer): every job ID / canonical URL in that run's `job-audit.md` **merged list** is skipped before opening — regardless of the status it ended with last time (matched, review, excluded, shallow-filtered or skipped) — and appears nowhere in this run's report. Only when that audit file is missing or has no merged list does the skip source fall back to the previous `report.md` tables; record that fallback in `limitations`.

With `common.dedupe.previousRunOnly` (`true` by default) no older run is read — the 24-hour window cannot reach it. With `common.dedupe.checkAppliedHistory` (`false` by default) the applied history is not scanned; applications from the previous run are covered because that run's audit is the previous-run set.

| Situation | Handling |
|---|---|
| Key in the most recent earlier run's `job-audit.md` merged list | Do not open, judge or list; count as previously reported (skipped) |
| Key only in that run's `report.md` (no audit) | Same handling, after the documented fallback |
| Applied in that earlier run | Already covered by the row above; never listed, never applied again |
| Same vacancy on two platforms, not applied (and `common.dedupe.crossSource` is `true`) | Keep the first source's row; annotate the second `⚠️ same job on <source>` |
| Explicit re-check override | Exempt the named keys; list normally and append `[reported MM-DD HH:MM]` |
| No earlier run | Check every card |

- A previous `review` or `excluded` row is not re-opened: the run that judged it is the authority for the 24-hour window. A config change or a failed page does not retroactively reopen it; only an explicit re-check override does.
- Markers never reduce today's opened count.
- The same URL appears once per run file; a repeated vacancy may appear again in a later run only as `[reported MM-DD HH:MM]` after an explicit override.
- Use `MM-DD HH:MM` in markers so a repeat points at the exact run.

## 13. Update an existing report

Only the current run's own file may be updated, and only by this run's later step (`job-apply`). Feed hiring posts belong to the separate feed pass. Never reopen or edit another run's report, and never merge two runs into one file.

Keep existing entries and evidence inside that file. Preserve `Agency / third-party postings` and `Feed-sourced jobs` sections and their rows. Add or correct only with new evidence. Never silently rewrite an old conclusion; state the reason when new config changes a decision. When the header's time range becomes outdated, update that line.

When a config change reclassifies a job (for example a previously excluded third-party posting now passes and belongs in `Agency / third-party postings`), move the row to the correct table, keep its evidence and counts consistent, and state the reason in Notes. Never leave the same job in two tables.
