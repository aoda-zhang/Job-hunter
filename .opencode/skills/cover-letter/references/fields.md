# Input JSON

One file per vacancy: `<run>/<Company>-<JobTitle>/cover-letter.json`.

The letter language is the JD language. Every free-text value below is written in
that language — the renderer assembles the letter but does not translate it.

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
  "opening": "Meine Erfahrung in der Entwicklung skalierbarer Frontend- und Backend-Anwendungen passt zu Ihrer Suche nach durchgängiger Softwareentwicklung.",
  "company_motivation": "Besonders interessant finde ich Gofore, weil Sie Kundenprojekte von der ersten Idee bis zum stabilen Betrieb begleiten.",
  "contribution": "Ich kann dazu meine Erfahrung in Frontend- und Backend-Entwicklung, automatisierten Tests und KI-gestütztem Engineering einbringen, um wartbare Lösungen zuverlässig umzusetzen.",
  "angle": "fullstack",
  "jd_requirements": [
    "Frontend- und Backend-Entwicklung",
    "Architektur und wartbare Systeme"
  ],
  "requirement_map": [
    {
      "requirement": "Frontend- und Backend-Entwicklung",
      "evidence_id": "M1",
      "proof_index": 0,
      "jd_quote": "Du hast fundierte Erfahrung in der Backend- und Frontend-Entwicklung"
    },
    {
      "requirement": "Architektur und wartbare Systeme",
      "evidence_id": "M1",
      "proof_index": 0,
      "jd_quote": "Du verstehst Softwarearchitekturen und technische Zusammenhänge"
    }
  ],
  "jd_file": "jd.txt",
  "gap": ""
}
```

For an English JD use `"language": "en"`, `"jd_language": "English"` and
English dynamic values. The fixed P2 evidence and PawHaven paragraph are inserted
by the renderer.

## Fields

| Field | Required | Fixed / dynamic | Notes |
|---|---|---|---|
| `language` | yes | from the JD | `en` or `de`; must equal `jd_language` |
| `jd_language` | yes | from the report row | `English` / `German` / `Other` / `Unknown`; `Other`/`Unknown` → `en` |
| `company` | yes | dynamic | recipient block |
| `company_short` | yes | dynamic | company name used in body; strip legal suffixes |
| `role` | yes | dynamic | gender suffixes removed automatically |
| `company_street` | no | dynamic | only when known |
| `company_city` | yes | dynamic | city only, never a region |
| `core_tech` | yes | dynamic | 2–4 named technologies supported by the JD; alignment metadata, not an automatic stack dump |
| `source` | yes | dynamic | job board/source (e.g. LinkedIn); used in the concise P1 source sentence |
| `contact_name` | no | dynamic | recruiter/hiring manager from the JD |
| `salutation` | no | dynamic | full JD name, never `Mr.`/`Ms.`/`Herr`/`Frau`; defaults to `Dear Hiring Manager,` / `Sehr geehrte Damen und Herren,` |
| `opening` | yes | dynamic | one evidence-backed sentence showing the strongest match between candidate experience and the role; mention 9+ years only when it strengthens the seniority match |
| `company_motivation` | yes | dynamic | one company-specific reason for interest, grounded in the JD or verified company information; appears in P3 |
| `contribution` | yes | dynamic | technical value the candidate can bring; follows company motivation in P3 and does not repeat P2 |
| `jd_requirements` | yes | dynamic | exactly 2 selected requirements, not the whole JD; written in the letter language |
| `approved` | no | local | `true` once the user has accepted the letter; batch runs must not overwrite it |
| `duplicate_of` | no | local | folder of the kept location when the same company + role was posted in several cities; never submit |
| `requirement_map` | yes | dynamic | one entry per requirement: `requirement`, `evidence_id`, `proof_index`, and verbatim `jd_quote` |
| `jd_file` | yes | local | path to the full posting, default `jd.txt` next to the letter; alignment gate fails without it |
| `angle` | yes | dynamic | `fullstack`, `frontend` or `ai`; the script selects fixed P2 evidence |
| `evidence_ids` | no | legacy | ignored by the renderer; do not write it |
| `proof_points` | no | legacy | ignored by the renderer; do not write it |
| `gap` | no | review only | unsupported JD requirement, never printed |

Fixed outside the JSON: header, date, DIN 5008 margins, P2 evidence wording,
PawHaven paragraph, P4 practical details, closing and signature — once per
language in `scripts/render.py`.

`jd.txt` holds the full posting (not a summary). `alignment.py` compares the
letter against it: requirement grounding, verbatim quotes, evidence mapping,
`core_tech`, `opening`, `company_motivation` and `contribution`. A letter
without `jd.txt` is not checkable and therefore fails.

Personal facts (first/last name, job title, years, Manulife achievements, work
permit, German level) live in the Git-ignored `cover-letter-personal.json`.

## German specifics

- Salutation with a known name: `Guten Tag Simon Meyer,` — the gender-neutral
  formal form. Never `Sehr geehrter Herr …` / `Sehr geehrte Frau …` unless the
  user explicitly asks.
- `opening`, `company_motivation`, `contribution` and
  `jd_requirements` must be written naturally in German, not translated by the
  renderer.
- P2 is inserted by the renderer and always contains the fixed PawHaven
  paragraph.
- Dates come out as `6. Dezember 2026`; an explicit `date` overrides the default.
- `closing` defaults to `Mit freundlichen Grüßen`.
