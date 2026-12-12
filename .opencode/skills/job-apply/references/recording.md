# Application records and reporting

Load when recording outcomes or updating the daily report, application log, help queue, or final summary.

## 6. Record results

Do not write `reports/job-index.json` (legacy). Record the same facts in `reports/applications/YYYY-MM-DD.md` and the job's Notes in this run's report:

- `jdLanguage`: `English` / `German` / `Other` / `Unknown`, taken from the report row (or detected on the page when missing).
- `easyApply`, `applyType`: `easy_apply` / `external` / `unknown`. An email address in the JD is recorded in the report Notes as an additional option; it never by itself changes the application decision.
- `applyStatus`: `not_started` / `inspected` / `submitted` / `blocked` / `failed` / `skipped`.
- `applyForm`: `inspected` / `blocked` / `not_external`.
- `coverLetterField`: `true` / `false` / `unknown`, based on the fields visible during discovery; this includes optional text and upload fields.
- `coverLetterDraft`: saved cover-letter path, or empty.
- `coverLetterRender`: `reused` / `rerendered` — what `ensure_pdf.py` printed for this vacancy, i.e. whether the stored PDF was already current or had to be rendered from a newer `cover-letter.json`.
- `coverLetterRequired`: `true` / `false` / `unknown`, plus the evidence text when it is `true` (asterisk label or the explicit instruction copied from the page).
- `applyChannel`: ATS name or host, e.g. `Greenhouse`, `Workday`, `Personio`.
- `applyUrl`: final application URL actually opened.
- `applyInspectedAt`: ISO date-time when the read-only external-form inspection was completed. Mandatory when `applyStatus` is `inspected`.
- `applyAttemptedAt`: ISO date-time of an actual application attempt. Mandatory for `submitted`, `blocked`, `failed` and `skipped`; not used for read-only inspection.
- `attempts`: append-only list, written during the attempt, one object per concrete step: `{"at": ISO time, "url": "...", "action": "navigate|scan|click|fill|select|upload|read", "result": "what the page answered", ...}`. A `scan` entry also carries `applyControls`, `formFields` and `waitedMs` (`apply-control-discovery.md`). Mandatory (non-empty) for every `blocked` and `failed` row; a `blocked` row claiming no form/empty page must contain a `scan` entry with `applyControls: 0` and `formFields: 0`.
- `attemptEvidence`: one line naming the concrete evidence for the recorded outcome — the `applyUrl` opened, the control clicked, the page/step reached and the exact on-screen text. Mandatory for every `blocked`, `failed` or `skipped` row; a row without it may not claim an ATS blocker.
- `applicationRef`: confirmation number/text only when the site shows one.
- `applyNote`: one short verifiable fact, e.g. `blocked: sign-in rejected` or `skipped: already applied on LinkedIn`.
- `verification`: `pass` only when `verification-recovery.md` passed every item; otherwise `fail: <item>` (and no submission). Also store the per-item object in the job's `fields.json`.
- `appliedOn`: set only when the application was actually submitted (user-confirmed, or `applications.externalApply: true`).

Write `reports/applications/YYYY-MM-DD.md` (create the directory when missing), merge with an existing file, never delete rows:

```markdown
# Applications — YYYY-MM-DD

| # | Company | Title | ATS | Status | Applied at | Link | Notes |
| 1 | Example GmbH | Senior Frontend Engineer | Greenhouse | Submitted | 21:48 | [Open](applyUrl) | confirmation received |
|---|---|---|---|---|---|---|---|
```

## 6a. Blocked-field queue (`help.json`)

`help.json` (repository root) is the machine-readable **question queue** and the user's to-do list. One entry = one distinct question/field, not tied to a company or date. It is local working state: Git-ignored, never published, and never receives applicant values copied from `job-hunter.config.json`. The committed template is `help.example.json`; the schema is `help.schema.json`.

Structure (enforced by `help.schema.json`):

```json
{
  "schemaVersion": 2,
  "updatedAt": "YYYY-MM-DD",
  "blockers": [
    {
      "id": "b-001",
      "field": "exact question/field label",
      "kind": "field",
      "reason": "why this question blocks applications",
      "status": "open",
      "answer": null
    }
  ]
}
```

- `kind` is always `field`. `help.json` stores only questions the user must answer; objective blockers (login, captcha, upload/document missing, infrastructure, unavailable, geo-block) are recorded in `reports/applications/YYYY-MM-DD.md` and the job's `fields.json`, never here.
- `status` is one of `open`, `answered`, `fixed`.
- `answer` is `null` while `open`; a non-empty string once `answered` or `fixed`.

Rules:

- Before filling a form, read `help.json`. `status: "answered"` → use `answer` for that question wherever it appears. `open` → still blocks and is reported again. `fixed` → the value is already in `job-hunter.config.json`.
- Every distinct unanswered question appends one object: the exact field/question label (required), `kind: "field"`, the concrete reason, `status: "open"`, `answer: null`. No date, company or role.
- University grades / GPA (`Abschlussnote`, `Durchschnittsnote`) never enter this file: the policy is to leave them blank and abandon a form that blocks on them, not to ask the user.
- One object per unique question. When the same question reappears for another company, reuse the existing entry; never add a duplicate open object.
- When the user answers, set `status: "answered"` and write the answer.
- Once the value is in `job-hunter.config.json` (or the flow is fixed), set `status: "fixed"`.
- `id` is `b-NNN`; the next id is the current maximum + 1. Never reuse or renumber an id.
- Update `updatedAt` whenever the file changes.
- Validate before saving: `jq empty help.json`. Never leave a trailing comma, comment or duplicate key; the file must stay valid JSON.

## 6b. Blocked section in the daily report

Every run that appends a question to `help.json` must also write the report's dedicated **Blocked / needs your answer** section (see `job-discovery/references/daily-report-format.md` §9). It lists question blockers only; objective blockers stay in their job row/Notes and the applications log.

1. Read `help.json` and take every `open` `kind: "field"` question. There is no date or company filter: the queue is global.
2. Write one row per entry: `id`, the exact question, why it blocks, and the action needed (`answer the question in help.json` / `retry next run`). Never include login, CAPTCHA, unavailable, infrastructure or upload blockers here.
3. Link `help.json` by path and state the open question count. Never paste applicant values into the report.
4. The section exists only when there is at least one open question; never write an empty section. A `fixed` entry may be listed as `Resolved`.
5. Keep the section in sync after any later field question is appended in the same run.

## 7. Report back

State: attempted, submitted, blocked, failed, skipped; the per-job status list with links; today's `help.json` questions with their ids and the exact question/config key needed to unblock each; . `attempted` counts only rows with an `attempts[]` record and an outcome read from their own page; a row that was opened but never reached a landing page is reported as `not_started`, not as attempted. Also state the exact number of matched vacancies that were never attempted, if any, and the explicit reason the pass ended. A pass that ended with matched jobs unattempted is incomplete and must be reported as such — never as done. Never claim a submit that was not confirmed on the page.