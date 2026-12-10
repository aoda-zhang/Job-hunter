# Input JSON

One file per vacancy: `<run>/<Company>-<JobTitle>/cover-letter.json`.

The letter language is the JD language. Every free-text value below is written in
that language — the renderer assembles, it does not translate.

## Example (German JD → German letter)

```json
{
  "language": "de",
  "jd_language": "German",
  "company": "Gofore",
  "company_short": "Gofore",
  "company_short": "Gofore",
  "role": "Software Engineer",
  "company_city": "Hannover, Germany",
  "core_tech": "React, TypeScript, Node.js",
  "source": "LinkedIn",
  "job_channel": "LinkedIn",
  "job_responsibility": "RESTful-Backend-Server",
  "company_business_or_product": "Energiehandelsplattform",
  "salutation": "Guten Tag Simon Meyer,",
  "contribution": "Gofore konzentriert sich auf [verifizierten Geschäfts- oder Produktkontext]. Besonders interessant finde ich [konkreter Aspekt des Angebots oder Ansatzes]. Ich würde gerne dazu beitragen, [breiter, rollenbezogener Mehrwert] in diesem Umfeld zu schaffen.",
  "jd_requirements": [
    "Frontend- und Backend-Entwicklung",
    "Architektur und wartbare Systeme"
  ],
  "jd_file": "jd.txt",
  "gap": ""
}
```

For an English JD use `"language": "en"`, `"jd_language": "English"` and English dynamic values. P1 uses a fixed sentence structure in `render.py`. The job channel, one fixed responsibility phrase classified from the JD, and verified company business/product context are dynamic. Do not repeat the role or company name in P1. P2 is inserted as a fixed paragraph and is independent of the JD.

## Fields

| Field | Required | Fixed / dynamic | Notes |
|---|---|---|---|
| `language` | yes | from the JD | `en` or `de`; must equal `jd_language` |
| `jd_language` | yes | from the report row | `English` / `German` / `Other` / `Unknown`; `Other`/`Unknown` → `en` |
| `company` | yes | dynamic | recipient block |
| `company_short` | yes | dynamic | retained for compatibility with existing letter data; no longer used in P1 |
| `role` | yes | dynamic | gender suffixes removed automatically |
| `company_street` | no | dynamic | only when known |
| `company_city` | yes | dynamic | city only, never `Hannover region` |
| `core_tech` | yes | dynamic | JD-grounded role metadata used by the existing alignment check; it is not a P3 writing input and must not become a technology list in P3 |
| `source` | yes | dynamic | existing source field retained for compatibility with current workflows |
| `job_channel` | yes | dynamic | where you found the role (LinkedIn, referral); used in P1 |
| `job_responsibility` | yes | derived from JD | exactly one language-specific fixed phrase: `end-to-end delivery` / `End-to-End-Bereitstellung`, `RESTful backend servers` / `RESTful-Backend-Server`, or `frontend applications` / `Frontend-Anwendungen` |
| `company_business_or_product` | yes | researched | verified product/platform/business context; for agencies, use clients' platforms/products only when the JD explicitly confirms client-system work |
| `jd_requires_fluent_german` | no | derived from JD | `true` only for an explicit fluent-German requirement; controls the optional A2 sentence in P4. |
| `contact_name` | no | dynamic | recruiter/hiring manager from the JD |
| `salutation` | no | dynamic | full JD name, never `Mr.`/`Ms.`/`Herr`/`Frau`; defaults to `Dear Hiring Manager,` / `Sehr geehrte Damen und Herren,` |
| `contribution` | yes | dynamic | complete P3 paragraph based on company research + JD role context: company-specific interest and potential contribution; no CV lookup, project details, technology list or repeated P2 proof. Length budget: 60–85 words (English), 30–45 words (German); see `p3-guidance.md` |
| `jd_requirements` | yes | dynamic | 2 JD requirements retained as role-context anchors for P3 relevance; they do not select, evaluate or modify P2 and should not force a technology list into P3 |
| `approved` | no | local | `true` once the user has accepted the letter; batch runs must not overwrite it |
| `duplicate_of` | no | local | folder of the kept location when the same company + role was posted in several cities; never submit |
| `jd_file` | yes | local | path to the saved posting, default `jd.txt` next to the letter; the alignment gate fails without it |
| `gap` | no | review only | unsupported JD requirement, never printed |

Fixed outside the JSON: header, date, margins, P4 template, closing and signature — once per language in `scripts/render.py`.

`jd.txt` holds the full posting text (not a summary). `alignment.py` uses it to
check that `jd_requirements` and `core_tech` are grounded in the posting and
that P3 retains some role-context relevance. This mechanical check does not
replace company research. P3 itself is researched from official company
sources plus the JD, never from the CV. P2 is excluded from alignment checks.
A letter without `jd.txt` is not checkable and therefore fails.

Personal facts (first/last name, job title, years, Manulife achievements, work
permit, German level) live in the Git-ignored `cover-letter-personal.json`.

## German specifics

- Salutation with a known name: `Guten Tag Simon Meyer,` — the gender-neutral
  formal form. Never `Sehr geehrter Herr …` / `Sehr geehrte Frau …` unless the
  user explicitly asks.
- P2 is inserted verbatim from the fixed German template and is identical across
  all German applications; it does not depend on the JD.
- Dates come out as `6. Dezember 2026`; an explicit `date` overrides the default.
- `closing` defaults to `Mit freundlichen Grüßen`.
