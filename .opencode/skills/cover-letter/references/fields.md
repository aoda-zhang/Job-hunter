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
  "role": "Software Engineer",
  "company_city": "Hannover, Germany",
  "core_tech": "React, TypeScript, Node.js",
  "source": "LinkedIn",
  "salutation": "Guten Tag Simon Meyer,",
  "company_business_or_product": "Ihre digitalen Gesundheitsplattformen",
  "relevance_to_my_experience": "sie mit meiner Erfahrung in der Entwicklung skalierbarer Webanwendungen verbunden sind",
  "contribution": "Ich bringe bei Gofore einen pragmatischen, durchgängigen Engineering-Ansatz ein: Anforderungen verstehen, sie in wartbare technische Lösungen übersetzen und Verantwortung für Implementierung und Auslieferung übernehmen. Meine Erfahrung in Frontend- und Backend-Entwicklung, automatisierten Tests und KI-gestütztem Engineering ermöglicht es mir, in unterschiedlichen Phasen Ihrer Kundenprojekte einen Beitrag zu leisten.",
  "jd_requirements": [
    "Frontend- und Backend-Entwicklung",
    "Architektur und wartbare Systeme"
  ],
  "jd_file": "jd.txt",
  "gap": ""
}
```

For an English JD use `"language": "en"`, `"jd_language": "English"` and English dynamic values. P2 is inserted as a fixed paragraph and is independent of the JD. The three English reference patterns for healthcare, internet/SaaS and financial technology are documented in `structure.md`. Adapt them to the actual employer and the candidate's broad experience; do not select an industry pattern mechanically. P1 must not contain project details, metrics, quantified outcomes or named technologies.

## Fields

| Field | Required | Fixed / dynamic | Notes |
|---|---|---|---|
| `language` | yes | from the JD | `en` or `de`; must equal `jd_language` |
| `jd_language` | yes | from the report row | `English` / `German` / `Other` / `Unknown`; `Other`/`Unknown` → `en` |
| `company` | yes | dynamic | recipient block |
| `company_short` | yes | dynamic | name used in P1; strip `GmbH`, `AG`, `SE`, `KG` |
| `role` | yes | dynamic | gender suffixes removed automatically |
| `company_street` | no | dynamic | only when known |
| `company_city` | yes | dynamic | city only, never `Hannover region` |
| `core_tech` | yes | dynamic | 2–4 named technologies grounded in the JD; use in P3 only when they support the company-specific technical contribution; never insert them into P1 |
| `source` | yes | dynamic | where you found the role (LinkedIn, referral) |\n| `jd_requires_fluent_german` | no | derived from JD | `true` only when the JD explicitly requires fluent German or an equivalent level; otherwise `false`. Controls the optional A2 sentence in P4. |
| `contact_name` | no | dynamic | recruiter/hiring manager from the JD |
| `salutation` | no | dynamic | full JD name, never `Mr.`/`Ms.`/`Herr`/`Frau`; defaults to `Dear Hiring Manager,` / `Sehr geehrte Damen und Herren,` |
| `company_business_or_product` | yes | dynamic | concise description of the company's actual product, service or business area; aim for 3–8 words, grounded in the JD |
| `relevance_to_my_experience` | yes | dynamic | authentic connection to the candidate's experience; aim for 12–25 words (guideline, not a hard limit) |
| `contribution` | yes | dynamic | technical value to this company, no company encyclopedia, no repeated numbers |
| `jd_requirements` | yes | dynamic | 2 relevant JD requirements used only to ground the company-specific P3 contribution; they are not mapped to or evaluated against P2 |
| `approved` | no | local | `true` once the user has accepted the letter; batch runs must not overwrite it |
| `duplicate_of` | no | local | folder of the kept location when the same company + role was posted in several cities; never submit |
| `jd_file` | yes | local | path to the saved posting, default `jd.txt` next to the letter; the alignment gate fails without it |
| `gap` | no | review only | unsupported JD requirement, never printed |

Fixed outside the JSON: header, date, DIN 5008 margins, P4 base text, closing, signature —
once per language in `scripts/render.py`. `jd_requires_fluent_german` controls the optional A2 sentence.

`jd.txt` holds the full posting text (not a summary). `alignment.py` uses it to
check that the selected `jd_requirements`, `core_tech`, and
`company_business_or_product` are grounded in the posting and that P3's
`contribution` reflects the selected requirements. P2 is excluded from this
alignment check. A letter without `jd.txt` is not checkable and therefore fails.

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
