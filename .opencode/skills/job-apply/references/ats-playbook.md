# Known ATS playbooks

Load only when the current application reaches one of the listed ATS screens.

## 4f. Known ATS screens (playbook)

Check this table before classifying a screen as a blocker. Each line is a screen that looks like a wall but is not.

| Screen | What it actually is | Correct handling |
|---|---|---|
| SuccessFactors CSX `/apply/email`: "Authentication screen … You don't need to have an account … Email Address … NEXT" | Guest entry point; the profile is created from the email as part of applying | Enter `applicant.email`, click `NEXT`, fill the form. Never record `registration required` |
| SuccessFactors "End Session / Continue Working / Cancel" | Stale-session prompt | `Continue Working` |
| Workday `/apply/applyManually` with 0 inputs and `Sign In` | Account wall | Choose `Apply Manually`, then `Create Account` and register with `applications.accountCreation` credentials; hand off only the verification code |
| SmartRecruiters autofill loop: `Stellenbezeichnung ist erforderlich`, `Weiter` does not advance | An auto-imported work-experience entry with an empty title/company | Open that entry, fill title + company (or delete the empty duplicate), then `Weiter`. Do not close the form |
| Ashby salary field: input with placeholder `Start typing…`, no visible options | Type-ahead combobox with salary ranges | Focus it, type the number (e.g. `65000`), `ArrowDown`, `Enter`; verify the chosen value before continuing |
| Typeform multi-select | Custom option rows with a max-N counter | Click the option **label/row**, not the inner checkbox; re-read the counter, then `Next` |
| GULP `Application without Profile` | Salesforce-embedded guest form | Click it, fill the fields inside the iframe; a `404` project URL is a real expiry |
| SuccessFactors `/careers?company=...` generic portal after Apply | Usually a redirect that lost the requisition | Reopen the job's own `apply` URL once before recording anything |
| SuccessFactors talent community: `/talentcommunity/apply/<id>` redirects to the portal home | Opening the apply href directly drops the session; the job page carries a visible `Jetzt bewerben »` / `Apply now »` control (often two hidden duplicates) | Scroll the job page and click the visible control, or wait for the sticky apply bar; do not navigate the apply href directly. If it still redirects, record the scan and keep blocked |
