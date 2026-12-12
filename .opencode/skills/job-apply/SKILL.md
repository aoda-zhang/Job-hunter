---
name: job-apply
description: Process every matched vacancy's allowed application channel, including one-click and employer/ATS forms when enabled; record outcomes and submit one at a time. Every eligible JD gets its own real attempt; a third-party/ATS error blocks only that vacancy, and only a primary-platform anomaly stops the run.
---


# Job Apply

This skill coordinates the application workflow. Detailed rules are stored in focused references and must be loaded only when the corresponding stage is reached. Do not load every reference at the start.

## Workflow

1. Read the user's local `job-hunter.config.json`; never substitute the example config.
2. Load `references/application-policy.md` for scope, candidate data, eligibility, account creation and global application constraints.
3. Before the first submission, run `.opencode/scripts/check-apply-policy.sh`. Stop on failure and report the exact conflict.
4. Process the matched vacancies sequentially. Preserve the Discovery-defined ordering and record a concrete outcome for each vacancy.
5. Load only the reference needed for the current channel or operation:
   - Platform one-click applications: `references/easy-apply.md`.
   - Employer / ATS navigation and per-job procedure: `references/external-ats.md`.
   - Form scanning, filling and mandatory verification: `references/form-handling.md`.
   - Deferred bot-check retries and trace audit: `references/retry-and-audit.md`.
   - Candidate field mapping: `references/field-mapping.md`.
   - Application log, fields.json and report updates: `references/application-records.md`.
6. Never submit before the mandatory live-page verification passes. Never solve CAPTCHA or bypass access controls.
7. After all matched rows have outcomes, run the coverage gate and complete the report.

## Reference loading rules

- Do not load ATS playbooks for one-click applications.
- Do not load form-handling details until an employer / ATS form is actually being processed.
- Load field mapping only when a form field needs mapping.
- Load retry and audit guidance only when a retry is queued or an audit is required.
- Load application-record guidance when recording or updating outcomes.

## 7. Report back

State: attempted, submitted, blocked, failed, skipped; the per-job status list with links; today's `help.json` questions with their ids and the exact question/config key needed to unblock each. `attempted` counts only rows with an `attempts[]` record and an outcome read from their own page; a row that was opened but never reached a landing page is reported as `not_started`, not as attempted. Also state the exact number of matched vacancies that were never attempted, if any, and the explicit reason the pass ended. A pass that ended with matched jobs unattempted is incomplete and must be reported as such — never as done. Never claim a submit that was not confirmed on the page.
