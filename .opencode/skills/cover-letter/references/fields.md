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
  "company_street": "",
  "company_city": "Hannover, Germany",
  "core_tech": "React, TypeScript, Node.js und NestJS",
  "source": "LinkedIn",
  "contact_name": "Simon Meyer",
  "salutation": "Guten Tag Simon Meyer,",
  "company_model": "Ihr Ansatz, ein Kundenproblem von der ersten Idee bis zum stabilen Betrieb zu begleiten",
  "value_offer": "dieselbe End-to-End-Verantwortung",
  "contribution": "Ich bringe bei Gofore einen pragmatischen, durchgängigen Engineering-Ansatz ein: Anforderungen verstehen, sie in wartbare technische Lösungen übersetzen und Verantwortung für Implementierung und Auslieferung übernehmen. Meine Erfahrung in Frontend- und Backend-Entwicklung, Anwendungsarchitektur, automatisierten Tests und KI-gestütztem Engineering ermöglicht es mir, in unterschiedlichen Phasen Ihrer Kundenprojekte einen Beitrag zu leisten und dabei Softwarequalität und langfristige Wartbarkeit im Blick zu behalten.",
  "jd_requirements": [
    "Frontend- und Backend-Entwicklung",
    "Architektur und wartbare Systeme",
    "Cloud & DevOps: CI/CD und automatisierte Deployments"
  ],
  "requirement_map": [
    {
      "requirement": "Frontend- und Backend-Entwicklung",
      "evidence_id": "M2",
      "proof_index": 1,
      "jd_quote": "Du hast fundierte Erfahrung in der Backend- und Frontend-Entwicklung"
    },
    {
      "requirement": "Architektur und wartbare Systeme",
      "evidence_id": "M1",
      "proof_index": 0,
      "jd_quote": "Du verstehst Softwarearchitekturen und technische Zusammenhänge"
    },
    {
      "requirement": "Cloud & DevOps: CI/CD und automatisierte Deployments",
      "evidence_id": "P2",
      "proof_index": 2,
      "jd_quote": "Du hast praktische Erfahrung mit Cloud-Plattformen wie AWS oder Azure, mit Containern und mit CI/CD."
    }
  ],
  "jd_file": "jd.txt",
  "evidence_ids": ["M1", "M2", "P2"],
  "proof_points": [
    "entwickelte ich wiederverwendbare Transaktionsmodule für Frontend und Backend einer Plattform, die inzwischen in 5 Märkten im Einsatz ist.",
    "Außerdem leitete ich die Frontend-Migration eines Onboarding-Prozesses für Investmentkonten und war an der Entwicklung der zugehörigen Node.js-API beteiligt, die heute monatlich über 1.000 neue Kundinnen und Kunden bedient.",
    "Neben meiner Arbeit entwickelte ich PawHaven, eine Open-Source-Plattform, und konzipierte die Full-Stack-Architektur mit 3 unabhängig deploybaren Services samt CI/CD und Produktiv-Deployment auf Cloudflare und Vercel."
  ],
  "gap": ""
}
```

For an English JD the same file with `"language": "en"`, `"jd_language": "English"`
and English values; the proof points then start with the verb (`I built …`).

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
| `core_tech` | yes | dynamic | 2–4 named technologies, mentioned once in P1 |
| `source` | yes | dynamic | where you found the role (LinkedIn, referral) |
| `contact_name` | no | dynamic | recruiter/hiring manager from the JD |
| `salutation` | no | dynamic | full JD name, never `Mr.`/`Ms.`/`Herr`/`Frau`; defaults to `Dear Hiring Manager,` / `Sehr geehrte Damen und Herren,` |
| `company_model` | yes | dynamic | JD phrase for how the company works; German: noun phrase + dash, no trailing comma |
| `value_offer` | yes | dynamic | what you bring to that model |
| `contribution` | yes | dynamic | technical value to this company, no company encyclopedia, no repeated numbers |
| `jd_requirements` | yes | dynamic | the 2 selected requirements, not the whole JD; written in the letter language |
| `approved` | no | local | `true` once the user has accepted the letter; batch runs must not overwrite it |
| `duplicate_of` | no | local | folder of the kept location when the same company + role was posted in several cities; never submit |
| `requirement_map` | yes | dynamic | one entry per requirement: `requirement`, `evidence_id`, `proof_index`, and `jd_quote` (verbatim from the JD; it is verified) |
| `jd_file` | yes | local | path to the saved posting, default `jd.txt` next to the letter; the alignment gate fails without it |
| `evidence_ids` | yes | dynamic | exactly 2 Manulife ids; P2 ends with the fixed PawHaven sentence (with GitHub link) |
| `proof_points` | yes | dynamic | 2 rewritten Manulife sentences for P2, in `language`; never copied from the CV; the fixed PawHaven sentence is appended by the renderer |
| `gap` | no | review only | unsupported JD requirement, never printed |

Fixed outside the JSON: header, date, DIN 5008 margins, P4, closing, signature —
once per language in `scripts/render.py`.

`jd.txt` holds the full posting text (not a summary). `alignment.py` compares the
letter against it: requirement grounding, verbatim quotes, evidence support,
`core_tech`, `company_model` and `contribution` vocabulary. A letter without
`jd.txt` is not checkable and therefore fails.

Personal facts (first/last name, job title, years, Manulife achievements, work
permit, German level) live in the Git-ignored `cover-letter-personal.json`.

## German specifics

- Salutation with a known name: `Guten Tag Simon Meyer,` — the gender-neutral
  formal form. Never `Sehr geehrter Herr …` / `Sehr geehrte Frau …` unless the
  user explicitly asks.
- `proof_points[0]` is written without the lead; the renderer prepends
  `In den vergangenen fünf Jahren `, so it starts with the verb.
- Dates come out as `6. Dezember 2026`; an explicit `date` overrides the default.
- `closing` defaults to `Mit freundlichen Grüßen`.
