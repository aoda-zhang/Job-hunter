# Cover letter structure (fixed skeleton)

One page, DIN 5008, A4, four paragraphs. The letter is written in the JD's
language: English or German. German: 250–300 words recommended, 220–350
allowed. English: 200–280 words recommended, 200–306 allowed. The layout, not
the word count, is the hard limit: closing and signature must stay inside the
2.0 cm bottom margin, and the fixed German paragraphs are longer than the
English ones, so German P3 is far shorter (see the per-language P3 budgets
below). The header, P1, P2, P4 and closing are fixed per language, except for P1's role, company and source fields. P2 is identical across applications. P3 is company- and JD-specific. The relocation city is the only P4 variable; the A2 sentence is conditional.

## Fixed vs dynamic

| Part | Fixed / dynamic | Rule |
|---|---|---|
| Header, date, margins, signature | fixed | from `cover-letter-personal.json` and config |
| Company, short name, role, city | dynamic | from the JD; role loses `(all genders)` / `(m/f/d)` |
| Salutation | format fixed, name dynamic | `Dear Simon Meyer,` / `Guten Tag Simon Meyer,` (full JD name, no gender title) |
| P1 — role + professional positioning | fixed wording; only role, company and job source are dynamic |
| P2 — proof | fixed per language | The complete Manulife, AI workflow and PawHaven paragraph is inserted verbatim and is never tailored to or evaluated against the JD |
| P3 — fixed Foundation + dynamic company alignment and contribution | hybrid | exact language-specific Foundation, then a researched company-interest sentence and a role-specific potential-contribution sentence; select one or two P2-derived capability anchors |
| P4 — practical details | fixed except for relocation city | The A2 sentence is included only when fluent German is explicitly required. |

## Paragraph formulas

Both languages share one structure. The fixed skeleton lives in `render.py`;
`{…}` are the JSON fields. All dynamic fields are written in the letter language.

### English (`language: "en"`)

**P1 (fixed wording; role, company and source are dynamic)**

> I came across the {role} opening at {company_short} on {source}. I currently work as a Senior Software Engineer with over 9 years of experience, specializing in full-stack development with React, TypeScript, and Node.js. I value maintainable architecture and thoughtful engineering decisions that improve product quality and user experience.

**P2 (fixed, approximately 115 words)**

> Over the past five years, I have contributed to the end-to-end delivery of core investment transaction capabilities, designing and developing reusable modules across React frontends and Node.js backends for a platform serving millions of investors and advisers across 5 markets. I also built a multi-agent AI engineering workflow powered by GitHub Copilot, integrating AI into the software development lifecycle from requirements analysis to feature delivery. The workflow was subsequently adopted by 3 engineering teams. Outside of work, I independently designed and built PawHaven, an open-source animal rescue platform, applying end-to-end design and AI-assisted full-stack development. It reinforced my belief in software engineering beyond coding: problem-solving, systems thinking, and continuous improvement. You can explore the project on GitHub: https://github.com/aoda-zhang/PawHaven-FullStack-React-NodeJS

**P3 (60–85 words; 60–75 when the A2 sentence applies; see `p3-guidance.md`)**

> {contribution}

The first sentence is immutable: `I am particularly interested in building software products that solve complex business problems through thoughtful engineering and a strong focus on user needs.` The second sentence names the company and explains a specific interest grounded in its official website. The third states a potential contribution tied to one or two selected P2 capability anchors and the JD.

**P4 (fixed; relocation city is dynamic)**

> I have a valid work permit for Germany and do not require visa sponsorship. My notice period is 30 days, and I am willing to relocate to {relocation_city}. Thank you for considering my application. I would be happy to discuss how I can contribute to your engineering team.

Optional A2 sentence: `My German is currently at A2 level, and I am actively improving it.`

Subject `Application as {role}` · salutation `Dear {contact_name},` · closing
`Kind regards` · date `6 December 2026`.

### German (`language: "de"`)

**P1 (fixed wording; role, company and source are dynamic)**

> Ich bin auf die Stelle als {role} bei {company_short} auf {source} aufmerksam geworden. Derzeit arbeite ich als Senior Software Engineer mit über 9 Jahren Berufserfahrung und spezialisiere mich auf Full-Stack-Entwicklung mit React, TypeScript und Node.js. Ich lege Wert auf wartbare Architekturen und durchdachte technische Entscheidungen, die Produktqualität und Nutzererfahrung verbessern.

**P2 (fixed, German equivalent)**

> In den vergangenen fünf Jahren habe ich zur End-to-End-Bereitstellung zentraler Investment-Transaktionsfunktionen beigetragen und wiederverwendbare Module für React-Frontends und Node.js-Backends einer Plattform entwickelt, die Millionen von Anlegern und Beratern in 5 Märkten bedient. Außerdem habe ich einen Multi-Agenten-Workflow für KI-gestütztes Engineering mit GitHub Copilot aufgebaut, der KI in den Softwareentwicklungszyklus integriert – von der Anforderungsanalyse bis zur Bereitstellung von Features. Der Workflow wurde anschließend von 3 Engineering-Teams übernommen. Neben meiner Arbeit habe ich PawHaven, eine Open-Source-Tierschutzplattform, eigenständig konzipiert und entwickelt und dabei End-to-End-Design sowie KI-gestützte Full-Stack-Entwicklung umgesetzt. Diese Erfahrung hat meine Überzeugung bestärkt, dass Softwareentwicklung über das Programmieren hinausgeht und Problemlösung, systemisches Denken und kontinuierliche Verbesserung umfasst. Das Projekt finden Sie auf GitHub: https://github.com/aoda-zhang/PawHaven-FullStack-React-NodeJS

**P3 (30–45 words; 25–35 when the A2 sentence applies; see `p3-guidance.md`)**

> {contribution}

The first sentence is immutable: `Ich interessiere mich besonders für Softwareprodukte, die komplexe geschäftliche Probleme durch durchdachte technische Ansätze und einen klaren Fokus auf Nutzerbedürfnisse lösen.` The second sentence names the company and explains a specific interest grounded in its official website. The third states a potential contribution tied to one or two selected P2 capability anchors and the JD.

**P4 (fixed; relocation city is dynamic)**

> Ich verfüge über eine gültige Arbeitserlaubnis für Deutschland und benötige kein Visum-Sponsoring. Meine Kündigungsfrist beträgt 30 Tage, und ich bin bereit, nach {relocation_city} umzuziehen. Vielen Dank für die Berücksichtigung meiner Bewerbung. Ich freue mich darauf, mit Ihnen zu besprechen, wie ich Ihr Engineering-Team unterstützen kann.

Optional A2 sentence: `Meine Deutschkenntnisse liegen derzeit auf A2-Niveau, und ich verbessere sie aktiv.`

Subject `Bewerbung als {role}` · salutation `Guten Tag {contact_name},` (never
`Herr`/`Frau`) · closing `Mit freundlichen Grüßen` · date `6. Dezember 2026`.

### P1 scope — professional positioning

P1 uses the same fixed professional-positioning message for every application. Only `role`, `company_short` and `source` vary. It has three functions:

1. identify the specific vacancy and where it was found;
2. establish the candidate's current Senior Software Engineer role, 9+ years of experience and full-stack focus, including React, TypeScript and Node.js;
3. communicate a consistent engineering philosophy: maintainable architecture and thoughtful decisions that improve product quality and user experience.

Do not add company-specific business claims, project evidence, metrics or extra sentences to P1. Company-specific motivation and value belong in P3. P1 states 9+ years of experience and names the approved core technologies; do not add another stack list to it.
- No `I think I would be a good fit` / `Ich denke, ich wäre geeignet`, no “what I
  want next”.
- P2 is immutable: do not select, score against JD requirements, rewrite,
  shorten, omit or tailor the paragraph. The renderer inserts it verbatim.
  Fixed A/B/C capability anchors are derived from P2 and may be selected for P3;
  no P2 wording or proof point is repeated.
- P3 is one hybrid paragraph: immutable Foundation → dynamic Company Alignment
  → dynamic Potential Contribution. Select one or two fixed P2 capability
  anchors. Keep research to approximately 3–5 minutes: inspect one relevant
  official company page and the JD, then stop. Do not consult the CV, seek
  additional sources, list technologies, repeat P2 evidence or invent company
  pain points. Name the company and include a verified detail that would not
  survive a company-name swap. See `p3-guidance.md`.

## Transitions

- P1 → P2: P2 starts with the fixed investment-transaction experience paragraph; no transition
  phrase or JD-specific selection is generated.
- P2 → P3: the fixed Foundation establishes the candidate's product-engineering
  perspective; the next sentence connects it to a verified company detail, and
  the final sentence states the role-relevant potential contribution.
- P3 → P4: P4 contains the fixed practical details.

The four paragraphs must read as one argument: positioning → fixed proof → company-specific interest/value → logistics. A paragraph that works after swapping the company name is too generic.

## Page geometry (DIN 5008 Form B)

| Margin | Value | Enforced by |
|---|---|---|
| left | 2.5 cm | `LEFT` |
| right | 2.0 cm | `RIGHT` |
| top | 4.5 cm letterhead zone (sender block sits in it) | `SENDER_Y` / address field |
| bottom | 2.0 cm minimum | pre-flight check in `render.py` |

The renderer measures the four paragraphs before drawing and raises an error when
the closing and signature would cross the bottom margin; it never lets the
signature slide into the margin. `render.py` also refuses more than one page.
