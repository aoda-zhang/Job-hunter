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
  "role": "Software Engineer",
  "company_city": "Hannover, Germany",
  "core_tech": "React, TypeScript, Node.js",
  "source": "LinkedIn",
  "job_channel": "LinkedIn",
  "job_responsibility": "Backend-Server",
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

For paragraph formulas, fixed wording and P1/P2 behavior, see `structure.md`. This file owns the JSON schema only.

## Fields

| Field | Required | Fixed / dynamic | Notes |
|---|---|---|---|
| `language` | yes | from the JD | `en` or `de`; must equal `jd_language` |
| `jd_language` | yes | from the report row | `English` / `German` / `Other` / `Unknown`; `Other`/`Unknown` → `en` |
| `company` | yes | dynamic | recipient block |
| `role` | yes | dynamic | gender suffixes removed automatically |
| `company_street` | no | dynamic | only when known |
| `company_city` | yes | dynamic | city only, never `Hannover region` |
| `core_tech` | yes | dynamic | JD-grounded role metadata used by the existing alignment check; it is not a P3 writing input and must not become a technology list in P3 |
| `source` | yes | dynamic | existing source field retained for compatibility with current workflows |
| `job_channel` | yes | dynamic | where you found the role (LinkedIn, referral); used in P1 |
| `job_responsibility` | yes | derived from JD | exactly one fixed phrase from the classification in `jd-analysis.md` |
| `company_business_or_product` | yes | researched | verified company/product context; see `jd-analysis.md` and `p3-guidance.md` |
| `jd_requires_fluent_german` | no | derived from JD | `true` only for an explicit fluent-German requirement; controls the optional A2 sentence in P4. |
| `contact_name` | no | dynamic | recruiter/hiring manager from the JD |
| `salutation` | no | dynamic | contact name or default; follow the formats in `structure.md` |
| `contribution` | yes | dynamic | complete P3 paragraph; follow `p3-guidance.md` for content and length |
| `jd_requirements` | yes | dynamic | two role-context anchors selected in `jd-analysis.md`; never use them to select or modify P2 |
| `approved` | no | local | `true` once the user has accepted the letter; batch runs must not overwrite it |
| `duplicate_of` | no | local | folder of the kept location when the same company + role was posted in several cities; never submit |
| `jd_file` | yes | local | path to the saved posting, default `jd.txt` next to the letter; the alignment gate fails without it |
| `gap` | no | review only | unsupported JD requirement, never printed |


`jd.txt` holds the full posting text. `alignment.py` requires it and checks JD grounding. See `jd-analysis.md` for capture and `p3-guidance.md` for P3 research.


Personal facts (first/last name, job title, years, Manulife achievements, work
permit, German level) live in the Git-ignored `cover-letter-personal.json`.

