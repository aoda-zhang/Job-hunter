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
  "p3_version": "hybrid_v1",
  "p3_review": {
    "selected_anchors": ["A", "C"],
    "anchor_rationale": "A unterstützt die Entwicklung komplexer Produktfunktionen; C passt zum nutzerorientierten Arbeitsablauf der Stelle.",
    "company_evidence": "[Verifizierter Fakt von der offiziellen Unternehmensseite]",
    "company_source_url": "https://www.example.com/product",
    "jd_role_evidence": "[Relevante, wörtlich aus der Stellenbeschreibung übernommene Verantwortung]"
  },
  "contribution": "Ich interessiere mich besonders für Softwareprodukte, die komplexe geschäftliche Probleme durch durchdachte technische Ansätze und einen klaren Fokus auf Nutzerbedürfnisse lösen. Gofore [konkreter, verifizierter Produkt- oder Geschäftskontext] interessiert mich besonders, weil [konkreter Grund]. Ich würde gerne dazu beitragen, [rollenbezogener Mehrwert].",
  "jd_requirements": [
    "Frontend- und Backend-Entwicklung",
    "Architektur und wartbare Systeme"
  ],
  "jd_file": "jd.txt",
  "gap": ""
}
```

For an English JD use `"language": "en"`, `"jd_language": "English"` and English dynamic values. P1 uses the fixed professional-positioning wording in `render.py`, with only the role, company name and job source varying. P2 is inserted as a fixed paragraph and is independent of the JD.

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
| `core_tech` | yes | dynamic | JD-grounded role metadata used by the existing alignment check; it is not a P3 writing input and must not become a technology list in P3 |
| `source` | yes | dynamic | where you found the role (LinkedIn, referral) |
| `jd_requires_fluent_german` | no | derived from JD | `true` only for an explicit fluent-German requirement; controls the optional A2 sentence in P4. |
| `contact_name` | no | dynamic | recruiter/hiring manager from the JD |
| `salutation` | no | dynamic | full JD name, never `Mr.`/`Ms.`/`Herr`/`Frau`; defaults to `Dear Hiring Manager,` / `Sehr geehrte Damen und Herren,` |
| `p3_version` | yes | fixed | exactly `hybrid_v1`; identifies the enforced P3 format |
| `p3_review` | yes | dynamic/internal | selected one or two anchor IDs, anchor rationale, verified company evidence, official source URL and JD role evidence (short verbatim JD excerpt); never rendered |
| `contribution` | yes | hybrid | exact language-specific Foundation + two dynamic sentences for company interest and potential contribution; 60–85 words (English), 30–45 words (German), with shorter limits when the P4 A2 sentence applies |
| `jd_requirements` | yes | dynamic | 2 JD requirements retained as role-context anchors for P3 relevance; they do not select, evaluate or modify P2 and should not force a technology list into P3 |
| `approved` | no | local | `true` once the user has accepted the letter; batch runs must not overwrite it |
| `duplicate_of` | no | local | folder of the kept location when the same company + role was posted in several cities; never submit |
| `jd_file` | yes | local | path to the saved posting, default `jd.txt` next to the letter; the alignment gate fails without it |
| `gap` | no | review only | unsupported JD requirement, never printed |

Fixed outside the JSON: header, date, margins, P4 template, closing and signature — once per language in `scripts/render.py`.

`jd.txt` holds the full posting text (not a summary). `alignment.py` uses it to
check that `jd_requirements` and `core_tech` are grounded in the posting and
that P3 retains role-context relevance. `p3_validation.py` enforces the fixed
Foundation, selected-anchor metadata, company name, evidence provenance and
anti-repetition constraints. These structural checks do not replace semantic
review against the fixed P2, official company source and JD. P2 is excluded from
JD scoring but its predefined capability anchors inform P3 value mapping.
A letter without `jd.txt` is not checkable and therefore fails.

Personal facts (first/last name, job title, years, Manulife achievements, work
permit, German level) live in the Git-ignored `cover-letter-personal.json`.

## German specifics

- Salutation with a known name: `Guten Tag Simon Meyer,` — the gender-neutral
  formal form. Never `Sehr geehrter Herr …` / `Sehr geehrte Frau …` unless the
  user explicitly asks.
- P2 is inserted verbatim from the fixed German template and is identical across
  all German applications; it does not depend on the JD. The fixed P3 Foundation
  is language-specific and is not dynamically rewritten.
- Dates come out as `6. Dezember 2026`; an explicit `date` overrides the default.
- `closing` defaults to `Mit freundlichen Grüßen`.
