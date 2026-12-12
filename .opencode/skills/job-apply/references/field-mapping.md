# Application field mapping

## Form-specific hard rules

Load these rules only when filling an application form. They govern candidate answers, language, and legal/consent fields.

- **Phone country comes from candidate config.** Use `applicant.phoneCountryCode` when the form has a country selector; do not infer it from the job location or a prefilled value. If the configured code is missing or cannot be selected, leave the field unresolved and record a blocker. Never substitute another country.

- **Language levels come from config.** Read `applications.screening.germanLevel` and `.englishLevel`. Use only a truthful equivalent of the configured CEFR level; never claim a higher level.

- **The cover letter follows the JD language; the rest of the form is English.** A German JD gets a German cover letter, an English JD an English one; the CV is never translated. Everything else typed into an application — free-text answers, motivation, additional information, uploaded documents other than the cover letter — stays in **English**, whatever `common.preferredReportLanguage` says. The report language is for the user's report; it never changes what an employer receives. Never attach an English letter to a vacancy whose recorded JD language is `German`, or the reverse.

- **University grades are never provided.** Any bachelor/master grade, GPA, `Abschlussnote` or `Durchschnittsnote` field is left empty, even when it is marked required. Click Submit once with it empty; if the empty grade blocks submission, abandon that application, record `blocked: university grade required (policy: leave blank)` in `fields.json` and the applications log, and mirror the same reason in the daily report. Never guess a grade, never open a `help.json` entry for it and never mark the job as submitted without a confirmed submission.

- **Earliest start date is based on the configured notice period, not a hardcoded date.** Read `applications.screening.noticePeriod`, parse its stated duration (for example, `30 days` or `1 month`), and add that duration to the current date using date arithmetic. If the notice period is missing or ambiguous, use `applications.screening.earliestStartDate` or `applicant.availableInGermanyFrom` only when it contains a valid full date that is not in the past; otherwise leave the field unanswered and record the missing configuration. Never calculate dates mentally or reuse a date from an earlier run. For a full date field write `YYYY-MM-DD`; never leave the day blank or write a month alone. For a relative option (`Sofort / 2 Wochen / 1 Monat / 2 Monate / 3 Monate / mehr als 3 Monate`, `Immediately / within 1 month / within 2 months / 3+ months`) pick the **smallest** bucket that contains the computed date.

- `applicant.governmentEmployee` is `null` until the user sets it. A government-official / public-sector / sanctions question with a `null` value is `blocked`; never default to `false`.

- Never answer legal declarations (background check, drug test, export control, sanctions, non-compete, criminal record, disability, veteran status, ethnicity, gender) unless the config covers them. Privacy, data-processing, talent-pool, contact and interview-recording consents are not legal declarations: always agree to them when filling and record `agreed`.

- Nationality and citizenship are facts from `applicant`; a nationality question is never answered from the company, the JD language or the candidate's location. A nationality answer never answers a work-authorization, visa, permit, sponsorship or right-to-work question — those come only from `applications.screening.workAuthorization` / `.workPermitStatus` / `.requiresSponsorship`.

## 5. Field mapping

| Form field | Source | Rule |
|---|---|---|
| First name / Given name | `applicant.firstName` | exact |
| Last name / Family name / Surname | `applicant.lastName` | exact |
| Native-script family name (e.g. `Familienname - Chinesisch`) | `applicant.nativeLastName` | exact; empty → leave blank |
| Native-script given name (e.g. `Vorname - Chinesisch`) | `applicant.nativeFirstName` | exact; empty → leave blank |
| Date of birth / Birthday | `applicant.dateOfBirth` | Exact ISO date, formatted as the form requests; never guess |
| Email | `applicant.email` | exact |
| Phone country selector / dial code | `applicant.phoneCountryCode` | **Select the country control FIRST, then type the local number.** Never paste `+86 …` into the number field: forms with a country dropdown reject the prefixed string and lose the country match. Only when the form has no country control may the number include the prefix. |
| Phone / Mobile number | `applicant.phone` | Use the configured number exactly; avoid duplicate country prefixes or truncation; re-verify using `verification-recovery.md` |
| Current location / City | `applicant.currentCity` | empty → leave blank |
| City on a form that only accepts German cities | `applicant.germanFormCity` | use it only when the form rejects the configured city |
| "Have you worked at <company>?" / "Do you have relatives at <company>?" | `applications.screening.workedAtCompanyOrRelative` | exact Yes/No |
| Country (address/residence) | `applicant.countryOfResidence` | never derive it from the job location; the phone country is read from `applicant.phoneCountryCode` |
| Nationality (free text) | `applicant.nationality` | exact; **always `Chinese`** |
| Country of citizenship (select) | `applicant.citizenships` | Select only a configured citizenship; never infer citizenship from location or phone code. |
| "Are you a national/citizen of <work country>?" | derived: `applicant.citizenships` vs the posting's work country | `Yes` only when the work country is in the list, otherwise `No`; the work country comes from the posting's stated location, never guessed |
| "Which country are you a citizen of?" (select) | `applicant.citizenships[0]` | exact option text |
| LinkedIn | `applicant.linkedinUrl` | empty → leave blank |
| Website / Portfolio | `applicant.portfolioUrl` | empty → leave blank |
| Resume / CV upload | `applicant.cvPath` | required |
| Cover letter | this vacancy's JD-specific generated template | whenever any cover-letter field is present, required or optional; upload only the PDF rendered from this vacancy's own `cover-letter.json` + `jd.txt`, in the JD's language, re-rendering it only when that JSON is newer than the PDF; a `Message to the Hiring Team` / `Message to the team` box uses this vacancy's shortened text version; `coverLetterRequired` records required status only and never gates completion |
| Privacy / data-processing / talent-pool / contact / interview-recording consent | — | always agree when filling; record `agreed` |
| Legally authorized to work in Germany | `applications.screening.workAuthorization` | never guess |
| Require visa sponsorship | `applications.screening.requiresSponsorship` | `null` + required → blocked |
| Earliest start date / availability | computed as today + `applications.screening.noticePeriod` | Use `YYYY-MM-DD` for date fields and the smallest relative bucket that contains the computed date; do not use a month-only value. |
| University grade / GPA / `Abschlussnote` / `Durchschnittsnote` | — | leave blank by policy; if the empty field blocks submission, abandon the job with `blocked: university grade required (policy: leave blank)`; never guess and never add to `help.json` |
| `Follow <company>` on the Easy Apply review step | — | check it; `Mark as top choice` stays unselected |
| Notice period | `applications.screening.noticePeriod` | exact |
| Current employer | `applicant.currentEmployer` | exact; empty + required → blocked |
| Desired weekly hours / "hours per week" | `applications.screening.weeklyHours` | exact; empty + required → blocked |
| Criminal record declaration | `applications.screening.criminalRecordDeclaration` | exact `Yes`/`No`; never default when the key is missing |
| Additional / secondary employment | `applications.screening.additionalEmployment` | exact `Yes`/`No`; never default when the key is missing |
| Work-style preference (1–6 scale) | `applications.screening.workStylePreference` | exact number; empty + required → blocked |
| Expected salary | `applications.screening.salaryExpectation` | never invent; empty + required → blocked |
| Years of experience | `applications.screening.yearsOfExperience` | exact |
| React years | `applications.screening.reactYears` | exact |
| German level | `applications.screening.germanLevel` | Use the configured CEFR level; map only to a truthful equivalent and never claim a higher level. |
| English level | `applications.screening.englishLevel` | Use the configured CEFR level; map only to a truthful equivalent and never claim a higher level. |
| Language-level option text (select/radio) | `applications.screening.germanLevel` / `.englishLevel` | Map only to a truthful equivalent of the configured CEFR level. Never select a higher level merely because the exact option is unavailable. |
| "Do you currently live in Germany?" / residence yes-no | `applicant.countryOfResidence` | `Yes` only when it is `Germany`; otherwise `No`; never infer from the LinkedIn profile location |
| "Number of completed projects with <technology>" / "How many projects…" | — | not in the config: a required answer is `blocked: unanswerable project count (<technology>)`; never substitute `techYears` |
| "Production experience with LLMs / RAG / agents?" | — | not in the config: a required answer is `blocked: unanswerable LLM experience`; never invent a project |
| Highest education | `applications.screening.highestEducation` | exact |
| Type of Bachelor degree (Arts / Science / Engineering) | `applications.screening.bachelorDegreeType` | `Bachelor of Arts` |
| Willing to relocate | `applications.screening.willingToRelocate` | boolean |
| Requires relocation support (paid move) | `applications.screening.requiresRelocationSupport` | `false` → `No`; never confuse with willingness to relocate |
| "Have you heard of <company> before?" | `applications.screening.heardOfCompanyBefore` | exact (`Yes (via LinkedIn)`); never claim prior knowledge of the product |
| Remote-work experience | `applications.screening.remoteExperience` | `none` → `This would be my first remote role`; never claim remote years |
| Cloud / AWS / Kubernetes / production-workload experience | `applications.screening.cloudYears` + `techYears` | exact configured years; missing + required → blocked |
| Street / house number / postcode / city / mailing address | `applications.screening.postalAddress.{street,postalCode,city,country}` | Fill only configured parts; if a required part is empty, record `blocked: no configured address`; never invent an address. |
| "Where would you like to work in general?" / work-mode preference | `common.workModes` | check every mode listed there (`Remote`, `Hybrid`, `On-site`); never narrow it to one mode |
| Government official / public sector | `applicant.governmentEmployee` | `null` → blocked |
| How did you hear about us | `applications.screening.howDidYouHear` | exact |
| Gender / "I identify as" | `applications.screening.gender` | exact; when unset, choose "Prefer not to say" only if that option exists |
| Ethnicity / veteran / disability | — | choose "Prefer not to say" / "Decline to answer" only when that option exists |
| Referred by someone at the company | `applications.screening.referredBy` | `null` → "No" |
| Background check consent | `applications.screening.backgroundCheckConsent` | `true` → agree, `false` → decline, `null` → blocked |
| Interview recording consent (e.g. Metaview) | `applications.screening.interviewRecordingConsent` | `true` → agree, `false` → decline |
| Project you could present / technical example | `applications.screening.projectHighlights` | paste the configured link(s) verbatim, one per line; never invent a project |
| Office attendance / "office-first?" / "come into the office?" / "willing to work X days in the office?" | `applications.screening.officeAttendance` + `help.json` b-023 | every willingness question → `Yes`; when asked how many days per week → `4`; never infer from `willingToRelocate` |
| Why this company / "short summary why applying" | `applications.screening.motivation` | `cover-letter` → use the shortened 3–5 sentence message version of the cover letter for that job, in the JD's language; empty + required → blocked |
| Work permit status (select) | `applications.screening.workPermitStatus` | exact option text; any yes/no right-to-work or permit question → `Yes`; never select a "no permit" option |
| Years with a named technology | `applications.screening.techYears["<technology>"]` | exact; missing or empty + required → blocked with the technology name |
| GitHub | `applicant.portfolioUrl` when it is a GitHub URL | exact |

Salary, availability and "tell us about yourself" free-text boxes use only the template and configured values, and are written in English. Only the cover letter (and its shortened message version) follows the JD's language. Never add experience, achievements or numbers that are not in the CV or config.

**Nationality and citizenship come only from config.** Answer nationality from `applicant.nationality` and citizenship from `applicant.citizenships`; answer residence separately from `applicant.countryOfResidence`. Never infer one from another.