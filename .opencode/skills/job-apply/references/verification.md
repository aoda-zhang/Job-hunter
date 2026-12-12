# Form verification

Load before submitting any application form. This checklist is mandatory for both external and one-click applications.

## 4c. Mandatory post-fill verification

Run this after every form is filled and before any Submit, for both external and Easy Apply flows. It is mandatory, not a memory check: read the values back from the live page and compare them with the config/CV.

Phone country must match `applicant.phoneCountryCode`, and the number must match `applicant.phone` exactly. Do not duplicate a country prefix or accept a different prefilled country. If the configured code cannot be selected, record a blocker and do not submit.

Checklist, in this order:

1. **Phone** — country selector matches `applicant.phoneCountryCode`; the full number matches `applicant.phone`; no duplicate prefix, truncation or missing digits.
2. **Identity** — first name, last name, email exact; native-script names only where the form asks.
3. **Dates** — date of birth, earliest start date, notice period exact. The start date must equal today + `noticePeriod`, shown as `YYYY-MM-DD` or the smallest relative bucket that contains it; a month-only value or `3+ months` for a one-month notice is a failure.
4. **Answers** — salary, work authorization, sponsorship, language levels, degree, office attendance, every yes/no answer against `field-mapping.md`. Every university-grade/GPA field is empty by policy; a filled grade is a failure.
5. **Files** — CV filename/content is the applicant's. If the form exposes any cover-letter field, the completed form must contain this vacancy's own JD-verified cover letter in the corresponding field (PDF attachment and/or text message); required/optional status does not change this. Verify the company, role and canonical job URL/job ID against the sibling `cover-letter.json` and `jd.txt`. A generic or cross-vacancy letter is a verification failure and there is no Submit. If no cover-letter field exists, no cover-letter attachment is expected.
6. **Form state** — every required field filled, no validation error, no hidden duplicate phone field left with another country.

Fix any mismatch with configured values only, then re-read the fixed field. Write the result to `<run>/<Company>-<JobTitle>/fields.json`:

```json
"verification": {
  "phone": "pass",
  "identity": "pass",
  "dates": "pass",
  "answers": "pass",
  "files": "pass",
  "form": "pass"
}
```

Use `"fail: <what>"` for a failed item. A failed item that cannot be fixed means `blocked` and no Submit. Only when every item is `pass` may you click Submit; after a step transition, validation error or prefill reload, run the verification again on the new step. A Submit without a recorded verification pass is a process failure: record `failed: verification missing` and never claim success.

**Verification values come from the live page, never from a template.** Write the `verification` object while the form is on screen, from values you just read back. A canned object copied from another vacancy, or `"pass"` on a form that was never reached, is fabricated evidence: record `failed: verification not read from live page` and do not claim the job as attempted. The same rule covers `attempts[]` (see `apply-control-discovery.md`): append an entry at the moment of the action, with its timestamp and URL — never reconstruct the log from memory after the pass.
