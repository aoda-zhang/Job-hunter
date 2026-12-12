# Platform one-click applications

Load only when the current vacancy exposes a platform one-click / Quick Apply flow.

## 4a. Easy Apply / Quick Apply

Run whenever no daily halt file exists. One vacancy at a time, in the single working tab.

1. Open the canonical job URL and confirm the posting is still open and the control is still a one-click apply.
2. Click the control once. Keep every prefilled value that matches the config; fill a missing required field from `field-mapping.md` (phone, city, …). Never overwrite the profile name or email with a different value.
3. Resume: use the CV already selected; upload `applicant.cvPath` only when the step has no valid resume. Cover letter: follow the cover-letter rules in `application-routing.md`. Whenever the one-click form exposes a cover-letter field, whether required or optional, provide the letter belonging to that exact vacancy: upload its own JD-verified PDF to a file field and enter its own shortened 3–5 sentence version in a text/message field. The legacy `applications.coverLetterMode` setting does not suppress this. The letter language follows that vacancy's JD.
4. Answer every screening question from `field-mapping.md`, the config or an `answered` `help.json` entry. Never guess and never invent a project, number, language level, degree or date. A required question with no configured answer: close the modal, record `blocked: unanswerable <exact field>`, append one `help.json` entry, and continue with the next vacancy — never submit a partial form.
5. Check `Follow <company>` when the review step offers it. Leave `Mark as top choice` unselected unless the user asked. Never use `Tailor resume with AI` or any other AI-assist control.
6. On the review page run **the mandatory post-fill verification in `verification-recovery.md`** against `field-mapping.md`, including the configured phone country code. Record the verification result in `fields.json`. Re-check the daily halt file immediately before Submit; if it appeared, abort without submitting. Only when every verification item is `pass`, submit once. Verify a confirmation state (`Application submitted`, confirmation text or reference). Record `submitted` and the application-log row.
7. Close the modal and the tab before the next vacancy. A validation error that the config can answer may be fixed once; a repeated error is `failed` with the exact text.