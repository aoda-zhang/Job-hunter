# Step 3 — JD review

Read this file after step 2. Open the `sent to JD review` rows one at a time, in `job-audit` order, and classify each from its own page.

## 1. Open once

1. Open the canonical URL, prefer the canonical URL, and confirm the posting is still open.
2. In that same visit extract: title, company, company size, city, work mode, employment type, posted age, technical keywords, poster type, business, `easyApply`, `applyType`, cover-letter hint, top-applicant marker. Note the JD's language only as context; it is never a check.
3. Never reopen a JD for a missing report field — write `Not stated` / `unknown` / `review` instead.
4. Reuse the single working tab from step 1: navigate it to each canonical URL. Do not open a second tab, not even for a fallback URL or a re-check — the merged list in `job-audit.md` is the search record, so the search page does not need to stay open. An apply-form tab (external ATS) is the only allowed second tab and is closed immediately after its row is written; a `fill`-mode tab the user must submit stays open and is reported. Close the working tab when the last row is written.

Strictly sequential: one posting, one tab, one row at a time.

## 2. Checks, in order — stop at the first confirmed mismatch

0. **Validity** — 404, redirect, or "no longer accepting applications" → expired/closed, skip.
1. **Job title** — strict. The page title (not the card) must contain one entry of `common.jobTitles.include` as a whole phrase, after lowercasing and stripping gender markers and punctuation. Translate a non-English title first — this is a title gate, not a language gate:
   - `Entwickler`/`Entwicklerin`/`Entwicklung` → `Developer`; `Ingenieur` → `Engineer`; `Softwareentwickler` → `Software Engineer`; `Frontend-Entwickler` → `Frontend Developer`; `Webentwickler` → `Web Developer`; `Fullstack-Entwickler` → `Fullstack Developer`; `Anwendungsentwickler` → `Application Developer`.
   - `Developer` = `Engineer`; `TS` → `TypeScript`, `JS` → `JavaScript`, `Dev` → `Developer`, `Sr.` → `Senior`, `Jr.` → `Junior`.
   - A title containing any `jobTitles.excludeWords` word is a confirmed mismatch even when a configured title also appears. Never widen the family for "frontend focus" or "fullstack".
2. **Poster type** — `direct`, `third_party` or `unknown`. `third_party` = staffing firm, headhunter, agency portal, "our client", "on behalf of", `im Auftrag`, `für unseren Kunden`, `Arbeitnehmerüberlassung`. A consultancy hiring for its own projects is `direct`. Unclear → `unknown`. With `thirdPartyPostings: exclude`, a confirmed `third_party` stops here as `not_matched`; with `separate` or `include`, continue — poster type is never a bypass.
3. **JD language — record only, never a check.** Record the dominant language of the description as `English`, `German`, `Other` or `Unknown` for the report's `JD language` column. It never excludes, defers, reorders or down-ranks a job and never sends it to review. A German JD that requires German is still a normal match.
3b. **Non-development role (pure QA / pure DevOps) — only after the full JD is read.** Apply this check only when the page title names pure testing (`QA`, `Quality Assurance`, `Tester`, `Testmanager`, `Softwaretester`) or pure operations (`DevOps`, `SRE`, `System Administrator`, `Infrastructure Engineer`, `Betriebsingenieur`). Confirm `not_matched` only when **all** of these hold, with the JD as evidence:
   - the responsibilities contain no design, development, implementation, coding, or feature/service/API work, and no writing of automation code or tooling;
   - the work is manual testing / test execution / test management, or operating infrastructure, CI/CD, monitoring and on-call support;
   - the JD does not ask for software engineering or development as a duty.
   **Any** development duty — including "automate tests", "write scripts", "Infrastructure as Code", "build internal tooling", "platform engineering", "develop services" — cancels the exclusion: the row continues through the normal checks and is applied to if it matches. A title alone is never enough. If the JD is truncated, unreadable, or any duty is ambiguous, keep the row and continue — never exclude on uncertainty. Record the reason as `non-development role: pure QA/DevOps (confirmed from full JD)` and quote the JD lines in the audit.

4. **CV technical stack** — the match set is `technicalKeywords.include`: the concrete terms from the applicant's CV **Frontend Development** and **Backend Development** sections. **Read the full JD before counting:** expand every `Show more` / `… more` / `expandable-text-button` (or read the complete description container) so a collapsed snippet is never used. Record `full JD read: yes`; if the page truncates, open the posting in the same tab and read it once. If the description still cannot be read completely, the count is `unknown` → `review`, never `not_matched`. Accept aliases: JS/JavaScript, TS/TypeScript, NodeJS/Node.js, ReactJS/React, Angular/AngularJS, VueJS/Vue/Vue.js, ExpressJS/Express. Match whole words/phrases: `React` must not match `reactive`, `Express` must not match `expression`, `Vue` must not match an unrelated word. Collect every distinct configured term that appears. **Any one distinct term is enough** (`minMatches`, default `1`). If the count is zero, it is `not_matched` with `technical stack: 0 CV terms after full JD` — even when the JD names Java, Spring, Python, C#, .NET, PHP, Go, Ruby, Kotlin, Scala, Kubernetes or DevOps — **except** when the full JD names no concrete technology at all (only generic wording such as "modern backend/frontend tools", "modern frameworks"): that is `unknown` → `review` with `JD names no specific stack`, never `not_matched`.
5. **Work mode** — only when `workModes` is a real subset. Missing → `unknown`.
6. **Employment type** — only when `employmentTypes` is a real subset. Missing → `unknown`.
7. **Seniority** — only when `seniority.include` is a real subset. Use title or explicit level, never bare years.
8. **Company business** — informational. One short phrase only when the JD states the product, market or industry; otherwise `Not stated`. Never infer it.

Disabled checks are skipped. Confirmed mismatch → `not_matched`, stop. Any `unknown` with no mismatch → `review`. Otherwise `matched`.

**No primary-stack gate. Any one CV term wins.** Never decide which stack is "primary". A single `technicalKeywords.include` term in the full JD — React, TypeScript, JavaScript, React Native, Vue.js, Angular, Redux, HTML, CSS, Node.js, NestJS or Express — makes the role `matched`, even when Java, Spring Boot, Python, C#, .NET, PHP, Go, Ruby, Kotlin or Scala is also present and `applications.screening.techYears` for it is `0`. The other stack is context only; the CV term does not have to be the role's core requirement or frontend-first.

**Generic terms never match alone.** `technicalKeywords.supportingOnly` — REST APIs, Microservices, Microfrontend, Responsive Web Design, Azure, Docker, Kubernetes, GitHub Actions, CI/CD, DevOps, Git, GitHub, Figma, Jira, Confluence, Agile/Scrum — only add context after a concrete CV term is present. A JD that mentions only these (for example Java/Spring/Kubernetes/DevOps) has zero CV terms and is `not_matched`.

- A Java/Spring Boot full-stack role whose JD says "Im Frontend fühlst du dich mit React und TypeScript zu Hause" → `matched` (React, TypeScript).
- A Python backend role that asks for "some React" → `matched` (React).
- A C#/.NET role whose JD lists Angular → `matched` (Angular).
- A Java/Spring role whose JD says only "REST APIs, Microservices, Kubernetes, CI/CD" → `not_matched` (`technical stack: 0 CV terms after full JD`); generic terms do not count alone.

**Third-party gate.** Only a `third_party` posting matched on every active dimension enters the agency/third-party section. A confirmed mismatch goes to Excluded with that reason; an `unknown` goes to review. Never assume full-time, English JD, work mode or seniority from the poster type.

## 3. Save matched postings

Active only when `common.saveMatchedJobs` is `true`. Skipped entirely when it is `false` or absent.

1. Immediately after a vacancy is classified `matched` — normal or confirmed agency/third-party — and **before** touching any Apply control, click that page's Save/bookmark control once.
2. Save is unconditional: it does not depend on `applications.enabled`, on the apply form being fillable, on the form being submitted, or on the user ever applying. `review`, `excluded`, expired and skipped rows are never saved. A save controlled from the search-result card is never used.
3. One click per vacancy. If the page already shows the saved state (`Saved` / `Gespeichert`, a filled bookmark icon), do not click — record `already saved`; never toggle an existing save off.
4. Verify after the click: the control must read `Saved` (localized `Gespeichert`, `收藏` etc.). Only then record `saved`. If the click left the page unchanged, record `not saved: control did not respond`.
5. Save only in the logged-in session you are already using. A login wall, account prompt or missing Save control is recorded as `not saved: login required` / `not saved: no save control` and the run continues — it is not a stop-all signal. Never create an account to save.
6. Where the Save control sits is platform-specific: see `linkedin.md` §9 and `indeed.md` §10.

## 4. Apply control

Record `easyApply` (`yes` / `no` / `unknown`), `applyType` (`easy_apply` / `external` / `unknown`) and `coverLetter` (`yes` / `no` / `unknown`) for every inspected vacancy. They never affect classification.

- `easy_apply` — when `applications.easyApply.enabled` is `true`, only record `easyApply: Yes` and `applyType: easy_apply`; the modal belongs to `job-apply`. Otherwise open the one-click form once, read-only, record every visible field (label, type, required, options, mapped value) into `<run>/<Company>-<JobTitle>/fields.json`, close it. **Discovery never types, uploads or submits in either mode.**
- `external` — click Apply once, confirm the destination leaves the platform, and inspect the employer form read-only: ATS, host, final `applyUrl`, blockers and every field into `fields.json`. `job-apply` files it after the report; an unanswered field/question is written by `job-apply` as `blocked: <reason>` in `fields.json` plus one `help.json` entry (`kind: "field"`, `status: "open"`), while objective blockers go only to `fields.json` and the applications log.
- `email` — when the JD explicitly says to apply by email (e.g. `schick uns eine Mail an …`, `send your CV to …`, `apply via email`), record `applyEmail: <address>` and the exact instruction in `fields.json`, and put **`可直接邮件申请：<email>（<what to send>）`** in the daily report Notes, e.g. `可直接邮件申请：hr@simpl.de（附 CV、项目说明和岗位匹配说明）`. This is an extra note: it does not change the apply decision or replace the normal apply control/channel.
- `unknown` — do not click; record it and leave the row for the user.

The daily report carries only the short `Apply form` status, never a field table.

## 5. Cover letters

Draft a cover letter for **every matched vacancy** — Easy Apply, external and every agency/third-party row — whenever `common.isNeededCover` is `true`, whether or not the form exposes a field. Every matched row is applied to in the same run, so every matched row gets its letter.

- When an application form is opened, `job-apply` fills every visible cover-letter field, required or optional; `applications.coverLetterMode` does not gate upload.
- "Required" is literal: a form's required marker **or** an explicit page/JD instruction ("make sure to upload your cover letter", "Anschreiben beifügen") both count. Copy the instruction wording into `fields.json` so `job-apply` cannot treat it as optional.
- The letter is written in the **JD's language**: `German` → `"language": "de"` / `"jd_language": "German"`, `English` → `en` / `English`; `Other`/`Unknown` falls back to English with the reason recorded. A German letter is written in German directly — never translate an English draft — and the CV stays unchanged. `render.py` and `check_letter.py` fail on any mismatch, so set both fields from the report row's `JD language`. `common.preferredReportLanguage` never decides the letter language.
- **Save the complete About the job text for cover-letter vacancies.** When a vacancy is `matched` and `common.isNeededCover` is `true`, copy the entire visible **About the job** section from that posting verbatim into `<run>/<Company>-<JobTitle>/jd.txt` as plain UTF-8 text. If the description shows `… more` / `Show more` / `Mehr anzeigen`, click it first and copy the expanded text. Preserve its original wording, paragraphs, bullets and section order; do not summarize, paraphrase, translate or omit parts. Add the company, published job title and canonical job URL as a short metadata header, clearly separated from the copied section. This file is part of that vacancy's daily-report bundle and must be published with it. Do not create `jd.txt` for vacancies that are not eligible for a cover letter. Also fill `requirement_map` in `cover-letter.json`: one entry per `jd_requirements` item with `evidence_id`, `proof_index` and the verbatim `jd_quote` from the copied section. `check_letter.py` fails without them — relevance is checked against the actual posting, not from memory.
- **P3 must be company-specific.** `contribution` must name the company and use at least two JD-specific business/domain facts; a paragraph that still works after swapping the company name fails. Run `check_letter.py` for every letter and `scripts/check_batch.py <run>` for the batch; do not upload or submit a letter that fails either check.
- A `Message to the Hiring Team` textarea counts as a cover-letter field: save a shortened 3–5 sentence version as `<run>/<Company>-<JobTitle>/message.md` and put the text in the report; no PDF.
- For a real upload use the `cover-letter` skill and template exactly — fill only placeholders, never invent, leave unfillable placeholders unchanged and tell the user.
- Save the JSON plus `<First>_<Last>_Cover_Letter.pdf` in this vacancy's folder and record the path. During an application, upload this PDF whenever the corresponding form exposes a cover-letter upload/attachment field, whether required or optional. For a text/message field, enter this vacancy's shortened message. The file must be rendered from this vacancy's own JSON and checked against its own `jd.txt`; never upload a generic letter or a letter belonging to another JD. Actual application submission remains governed by the application-mode switches, not by the cover-letter rule.
- If the template is missing, stop that step and tell the user to copy `cover-letter-template-example.md`.
- **Letters are final before the report is written.** `report.md` is the last artifact of the discovery phase: write it only after every matched vacancy's letter is rendered and passes `check_letter.py` / `check_batch.py`. The scheduled wrapper starts the apply phase as soon as `report.md` carries its summary table, so a report written first lets apply reach a letter that is still being patched.

## 6. Output

- `matched` and `review` rows go to the report tables; `not_matched` goes to the excluded table. Every row that was inspected is recorded in this run's report and audit only.
- An email option (`applyEmail`) is recorded in the report Notes (`可直接邮件申请：<email>（<what to send>）`); it does not change the apply decision. The normal apply control/channel is still used.
- Record `jdLanguage` (`English` / `German` / `Other` / `Unknown`) for every inspected vacancy. It never changes the match verdict or the application order, but it does decide the cover letter language.
- Record `posterType` for every inspected vacancy; record `business` only from an explicit JD statement. For `third_party`, the client goes in Notes.
- Record the `saved` state (`saved` / `already saved` / `not saved: <reason>`) for every matched row in the report's `Saved` column; review and excluded rows are never saved.
- Read the top-applicant marker only when the platform reference defines it and the config enables it (LinkedIn: `platforms.LinkedIn.premium`). It orders rows and is never a check.
- Never score fit, never filter on years, salary, visa, industry, architecture or company size. Record only page facts.

Report structure and columns: `daily-report-format.md`.
