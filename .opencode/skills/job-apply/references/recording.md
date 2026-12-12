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
- `attempts`: append-only list, written during the attempt, one object per concrete step: `{"at": ISO time, "url": "...", "action": "navigate|scan|click|fill|select|upload|read", "result": "what the page answered", ...}`. A `scan` entry also carries `applyControls`, `formFields` and `waitedMs` (§4e). Mandatory (non-empty) for every `blocked` and `failed` row; a `blocked` row claiming no form/empty page must contain a `scan` entry with `applyControls: 0` and `formFields: 0`.
- `attemptEvidence`: one line naming the concrete evidence for the recorded outcome — the `applyUrl` opened, the control clicked, the page/step reached and the exact on-screen text. Mandatory for every `blocked`, `failed` or `skipped` row; a row without it may not claim an ATS blocker.
- `applicationRef`: confirmation number/text only when the site shows one.
- `applyNote`: one short verifiable fact, e.g. `blocked: sign-in rejected` or `skipped: already applied on LinkedIn`.
- `verification`: `pass` only when §4c passed every item; otherwise `fail: <item>` (and no submission). Also store the per-item object in the job's `fields.json`.
- `appliedOn`: set only when the application was actually submitted (user-confirmed, or `applications.externalApply: true`).

Write `reports/applications/YYYY-MM-DD.md` (create the directory when missing), merge with an existing file, never delete rows:

```markdown
# Applications — YYYY-MM-DD

| # | Company | Title | ATS | Status | Applied at | Link | Notes |
| 1 | Example GmbH | Senior Frontend Engineer | Greenhouse | Submitted | 21:48 | [Open](applyUrl) | confirmation received |
|---|---|---|---|---|---|---|---|
```

Status values: `Inspected` (terminal only when `externalApply` is `false`), `Submitted`, `Blocked`, `Failed`, `Skipped`. `Blocked` means the form cannot be completed (missing required answer, login, upload restriction, or a daily halt); an unsupported channel is `Skipped` and never `Blocked`; a submit without confirmation is `Failed`. Notes name the exact blocker or missing config key. When `applications.externalApply` is `false`, employer/ATS forms remain read-only: record `applyStatus: "inspected"`, `applyForm: "inspected"` or `"blocked"` according to discovery, `applyAttemptedAt` and the explicit `applyNote` from discovery; add the `Inspected` row to the applications log. The coverage gate accepts `inspected` only under this Boolean setting; platform one-click applications are still handled by §4a. A third-party ATS reason (`Blocked`, `Failed`, or an ATS-based `Skipped`) may be recorded only after an actual attempt on that vacancy. A matched vacancy that was never opened is `not_started`, never `Blocked`, `Failed` or `Skipped.

**The coverage gate reports work; it is never something to satisfy by editing the record.** `check-apply-coverage.sh` reads this run's report, `reports/applications/` and each `fields.json`. Never change a status cell, a log row, a note or an evidence string so that the gate passes — that converts an unattempted vacancy into a false claim. If the gate fails, the fix is another attempt on the listed vacancy, not a relabel. Never write `blocked` for a row that lacks an `attempts[]` record, and never rewrite `not_started` as `blocked` to close the list.

Update this run's report too (the file this run created, `reports/daily/YYYY-MM-DD/YYYY-MM-DD-HHMM/report.md`): set `External applications submitted` in the run summary (per-source column plus total), keep the report's `JD language` values accurate if one was detected late, add ``[applied MM-DD HH:MM]` or `[apply blocked MM-DD HH:MM]` to the job's Notes as defined in `daily-report-format.md`, and keep the inspected field table in `<run>/<Company>-<JobTitle>/fields.json` **only for jobs that were not successfully submitted** (never in the report itself): `blocked`, `failed` and inspected-only rows keep their block; a job submitted successfully gets no block (its `Apply form` cell reads `Submitted`) and is recorded only in `reports/applications/`. A newly submitted row leaves its source section and moves to the global `Submitted` section (see `daily-report-format.md` 4.3), so renumber the source section's `#`, drop the row's apply-form block and renumber the remaining blocks. Every submitted row — external or Easy Apply — moves the same way. A row that was skipped because another platform already had the application is never touched.

`reports/applications/` is local only. Never publish it to `common.reportRepo`; it contains personal data.

Every result other than `submitted` — `blocked`, `failed`, or `skipped` because the flow could not be confirmed or the browser failed — must end that job's Notes in today's daily report with the not-submitted marker **written in `common.preferredReportLanguage`** (`Not auto-submitted: <reason>` is the semantic marker only, never a literal in a non-English report; Chinese: `未自动提交：<原因>`), using the same concrete wording as the applications row. A third-party bot check that went through §4d is written only after its retry pass: the marker names the check and the retry count (e.g. `未自动提交：Cloudflare 校验（重试 2 次仍失败）`), and a retry that succeeded leaves the row `Submitted` with no marker. The rest of the Notes cell is in the report language too. A submitted row never carries the marker. An Easy Apply row that was not submitted does need it, exactly like an external row.

# Applications — YYYY-MM-DD

| # | Company | Title | ATS | Status | Applied at | Link | Notes |
| 1 | Example GmbH | Senior Frontend Engineer | Greenhouse | Submitted | 21:48 | [Open](applyUrl) | confirmation received |
|---|---|---|---|---|---|---|---|
```

Status values: `Inspected` (terminal only when `externalApply` is `false`), `Submitted`, `Blocked`, `Failed`, `Skipped`. `Blocked` means the form cannot be completed (missing required answer, login, upload restriction, or a daily halt); an unsupported channel is `Skipped` and never `Blocked`; a submit without confirmation is `Failed`. Notes name the exact blocker or missing config key. When `applications.externalApply` is `false`, employer/ATS forms remain read-only: record `applyStatus: "inspected"`, `applyForm: "inspected"` or `"blocked"` according to discovery, `applyAttemptedAt` and the explicit `applyNote` from discovery; add the `Inspected` row to the applications log. The coverage gate accepts `inspected` only under this Boolean setting; platform one-click applications are still handled by §4a. A third-party ATS reason (`Blocked`, `Failed`, or an ATS-based `Skipped`) may be recorded only after an actual attempt on that vacancy. A matched vacancy that was never opened is `not_started`, never `Blocked`, `Failed` or `Skipped.

**The coverage gate reports work; it is never something to satisfy by editing the record.** `check-apply-coverage.sh` reads this run's report, `reports/applications/` and each `fields.json`. Never change a status cell, a log row, a note or an evidence string so that the gate passes — that converts an unattempted vacancy into a false claim. If the gate fails, the fix is another attempt on the listed vacancy, not a relabel. Never write `blocked` for a row that lacks an `attempts[]` record, and never rewrite `not_started` as `blocked` to close the list.

Update this run's report too (the file this run created, `reports/daily/YYYY-MM-DD/YYYY-MM-DD-HHMM/report.md`): set `External applications submitted` in the run summary (per-source column plus total), keep the report's `JD language` values accurate if one was detected late, add ``[applied MM-DD HH:MM]` or `[apply blocked MM-DD HH:MM]` to the job's Notes as defined in `daily-report-format.md`, and keep the inspected field table in `<run>/<Company>-<JobTitle>/fields.json` **only for jobs that were not successfully submitted** (never in the report itself): `blocked`, `failed` and inspected-only rows keep their block; a job submitted successfully gets no block (its `Apply form` cell reads `Submitted`) and is recorded only in `reports/applications/`. A newly submitted row leaves its source section and moves to the global `Submitted` section (see `daily-report-format.md` 4.3), so renumber the source section's `#`, drop the row's apply-form block and renumber the remaining blocks. Every submitted row — external or Easy Apply — moves the same way. A row that was skipped because another platform already had the application is never touched.

`reports/applications/` is local only. Never publish it to `common.reportRepo`; it contains personal data.

Every result other than `submitted` — `blocked`, `failed`, or `skipped` because the flow could not be confirmed or the browser failed — must end that job's Notes in today's daily report with the not-submitted marker **written in `common.preferredReportLanguage`** (`Not auto-submitted: <reason>` is the semantic marker only, never a literal in a non-English report; Chinese: `未自动提交：<原因>`), using the same concrete wording as the applications row. A third-party bot check that went through §4d is written only after its retry pass: the marker names the check and the retry count (e.g. `未自动提交：Cloudflare 校验（重试 2 次仍失败）`), and a retry that succeeded leaves the row `Submitted` with no marker. The rest of the Notes cell is in the report language too. A submitted row never carries the marker. An Easy Apply row that was not submitted does need it, exactly like an external row.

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