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
4. **Technical keywords** — per `technicalKeywords.matchMode`, accepting JS/JavaScript, TS/TypeScript, NodeJS/Node.js, ReactJS/React, Angular/AngularJS, VueJS/Vue/Vue.js aliases. **Read the full JD before counting:** expand every `Show more` / `… more` / `expandable-text-button` (or read the complete description container) so a collapsed snippet is never used. Record `full JD read: yes`; if the page truncates, open the posting in the same tab and read it once. If the description still cannot be read completely, the count is `unknown` → `review`, never `not_matched`. Collect every distinct configured term that appears. If the count is below `technicalKeywords.minMatches` (default `1`), it is `not_matched` with `technical stack: <n> configured matches after full JD` — **except** when the full JD names no concrete technology at all (only generic wording such as "modern backend/frontend tools", "modern frameworks"): that is `unknown` → `review` with `JD names no specific stack`, never `not_matched`. If the JD names a different concrete stack (Java, Spring, Python, C#, .NET, PHP, Go, Ruby, Kotlin, Scala, …), keep `not_matched` with that stack as evidence.
5. **Work mode** — only when `workModes` is a real subset. Missing → `unknown`.
6. **Employment type** — only when `employmentTypes` is a real subset. Missing → `unknown`.
7. **Seniority** — only when `seniority.include` is a real subset. Use title or explicit level, never bare years.
8. **Company business** — informational. One short phrase only when the JD states the product, market or industry; otherwise `Not stated`. Never infer it.

Disabled checks are skipped. Confirmed mismatch → `not_matched`, stop. Any `unknown` with no mismatch → `review`. Otherwise `matched`.

**Primary-stack gate.** Before accepting a technical-keyword hit, check the JD's primary stack. If the role's main language/framework is in `common.jobTitles.stackExclude` and `applications.screening.techYears` for it is `0`, classify `not_matched` with reason `primary stack: <stack>`. A secondary mention of React/TypeScript does not override a Java/Python primary stack. Examples:

- A Java/Spring Boot backend role that mentions React in the product description → `not_matched` (`primary stack: Java/Spring Boot`).
- A Python backend role that asks for "some React" → `not_matched` (`primary stack: Python`).
- A React/TypeScript role that mentions Python for a small internal tool → keep, because the primary stack is frontend/TypeScript.
- An Angular or Vue frontend role that asks for "minor backend adjustments (Java, Kotlin, Python)" → keep, because the primary stack is Angular/Vue/frontend; the backend mention is secondary.
- A Java/Spring full-stack role where Angular is only the UI layer → `not_matched` (`primary stack: Java/Spring`) when `techYears.Java` is `0`.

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
- `unknown` — do not click; record it and leave the row for the user.

The daily report carries only the short `Apply form` status, never a field table.

## 5. Cover letters

Draft a cover letter for **every matched vacancy** — Easy Apply, external and every agency/third-party row — whenever `common.isNeededCover` is `true`, whether or not the form exposes a field. Every matched row is applied to in the same run, so every matched row gets its letter.

- Generation is unconditional; only the upload follows `applications.coverLetterMode`.
- "Required" is literal: a form's required marker **or** an explicit page/JD instruction ("make sure to upload your cover letter", "Anschreiben beifügen") both count. Copy the instruction wording into `fields.json` so `job-apply` cannot treat it as optional.
- The letter is written in the **JD's language**: `German` → `"language": "de"` / `"jd_language": "German"`, `English` → `en` / `English`; `Other`/`Unknown` falls back to English with the reason recorded. A German letter is written in German directly — never translate an English draft — and the CV stays unchanged. `render.py` and `check_letter.py` fail on any mismatch, so set both fields from the report row's `JD language`. `common.preferredReportLanguage` never decides the letter language.
- **Save the posting and map it.** Write the full JD text to `<run>/<Company>-<JobTitle>/jd.txt` and fill `requirement_map` in `cover-letter.json`: one entry per `jd_requirements` item with `evidence_id`, `proof_index` and the verbatim `jd_quote` from the JD. `check_letter.py` fails without them — relevance is checked against the real posting, not from memory.
- A `Message to the Hiring Team` textarea counts as a cover-letter field: save a shortened 3–5 sentence version as `<run>/<Company>-<JobTitle>/message.md` and put the text in the report; no PDF.
- For a real upload use the `cover-letter` skill and template exactly — fill only placeholders, never invent, leave unfillable placeholders unchanged and tell the user.
- Save the JSON plus `<First>_<Last>_Cover_Letter.pdf` and record the path. Never upload or submit it.
- If the template is missing, stop that step and tell the user to copy `cover-letter-template-example.md`.

## 6. Output

- `matched` and `review` rows go to the report tables; `not_matched` goes to the excluded table. Every row that was inspected is recorded in this run's report and audit only.
- Record `jdLanguage` (`English` / `German` / `Other` / `Unknown`) for every inspected vacancy. It never changes the match verdict or the application order, but it does decide the cover letter language.
- Record `posterType` for every inspected vacancy; record `business` only from an explicit JD statement. For `third_party`, the client goes in Notes.
- Record the `saved` state (`saved` / `already saved` / `not saved: <reason>`) for every matched row in the report's `Saved` column; review and excluded rows are never saved.
- Read the top-applicant marker only when the platform reference defines it and the config enables it (LinkedIn: `platforms.LinkedIn.premium`). It orders rows and is never a check.
- Never score fit, never filter on years, salary, visa, industry, architecture or company size. Record only page facts.

Report structure and columns: `daily-report-format.md`.
