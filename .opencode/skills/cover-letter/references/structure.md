# Cover letter structure (fixed skeleton)

One page, DIN 5008, A4, four paragraphs. The letter is written in the JD's
language: English or German. German: 250–300 words recommended, 220–350
allowed. English: 200–280 words recommended, 200–306 allowed. The layout, not
the word count, is the hard limit: closing and signature must stay inside the
2.0 cm bottom margin, and the fixed German paragraphs are longer than the
English ones, so German P3 is far shorter (see the per-language P3 budgets
below). The header, P1, P2, P4 and closing are fixed per language, with P1's job channel, JD-responsibility classification and company business/product context dynamic. P2 is identical across applications. P3 is company- and JD-specific. The relocation city is the only P4 variable; the A2 sentence is conditional.

## Fixed vs dynamic

| Part | Fixed / dynamic | Rule |
|---|---|---|
| Header, date, margins, signature | fixed | from `cover-letter-personal.json` and config |
| Company, short name, role, city | dynamic | from the JD; role loses `(all genders)` / `(m/f/d)` |
| Salutation | format fixed, name dynamic | `Dear Simon Meyer,` / `Guten Tag Simon Meyer,` (full JD name, no gender title) |
| P1 — professional positioning + JD responsibility + company context | fixed structure; job channel, one classified JD responsibility and verified company context are dynamic |
| P2 — proof | fixed per language | The complete Manulife, AI workflow and PawHaven paragraph is inserted verbatim and is never tailored to or evaluated against the JD |
| P3 — company-specific interest and potential contribution | dynamic | researched company context, why it interests you, and the broad value you could contribute |
| P4 — practical details | fixed except for relocation city | The A2 sentence is included only when fluent German is explicitly required. |

## Paragraph formulas

Both languages share one structure. The fixed skeleton lives in `render.py`;
`{…}` are the JSON fields. All dynamic fields are written in the letter language.

### English (`language: "en"`)

**P1 (fixed structure; job channel, JD-responsibility category and company context are dynamic)**

> I came across the position on {job_channel}. As a Senior Software Engineer with 9 years of experience in full-stack development, I’d like to take care of your {job_responsibility} and contribute to the sustainable success of your {company_business_or_product}.

**P2 (fixed, approximately 115 words)**

> Over the past five years, I have contributed to the end-to-end delivery of core investment transaction capabilities, designing and developing reusable modules across React frontends and Node.js backends for a platform serving millions of investors and advisers across 5 markets. I also built a multi-agent AI engineering workflow powered by GitHub Copilot, integrating AI into the software development lifecycle from requirements analysis to feature delivery. The workflow was subsequently adopted by 3 engineering teams. Outside of work, I independently designed and built PawHaven, an open-source animal rescue platform, applying end-to-end design and AI-assisted full-stack development. It reinforced my belief in software engineering beyond coding: problem-solving, systems thinking, and continuous improvement. You can explore the project on GitHub: https://github.com/aoda-zhang/PawHaven-FullStack-React-NodeJS

**P3 (7–8 lines, 60–85 words; 60–75 when the A2 sentence applies; see `p3-guidance.md`)**

> {contribution}

**P4 (fixed; relocation city is dynamic)**

> I have a valid work permit for Germany and do not require visa sponsorship. My notice period is 30 days, and I am willing to relocate to {relocation_city}. Thank you for considering my application. I would be happy to discuss how I can contribute to your engineering team.

Optional A2 sentence: `My German is currently at A2 level, and I am actively improving it.`

Subject `Application as {role}` · salutation `Dear {contact_name},` · closing
`Kind regards` · date `6 December 2026`.

### German (`language: "de"`)

**P1 (fixed structure; job channel, JD-responsibility category and company context are dynamic)**

> Ich bin auf die Stelle auf {job_channel} aufmerksam geworden. Als Senior Software Engineer mit 9 Jahren Erfahrung in der Full-Stack-Entwicklung möchte ich mich um Ihre {job_responsibility} kümmern und zum nachhaltigen Erfolg Ihrer {company_business_or_product} beitragen.

**P2 (fixed, German equivalent)**

> In den vergangenen fünf Jahren habe ich zur End-to-End-Bereitstellung zentraler Investment-Transaktionsfunktionen beigetragen und wiederverwendbare Module für React-Frontends und Node.js-Backends einer Plattform entwickelt, die Millionen von Anlegern und Beratern in 5 Märkten bedient. Außerdem habe ich einen Multi-Agenten-Workflow für KI-gestütztes Engineering mit GitHub Copilot aufgebaut, der KI in den Softwareentwicklungszyklus integriert – von der Anforderungsanalyse bis zur Bereitstellung von Features. Der Workflow wurde anschließend von 3 Engineering-Teams übernommen. Neben meiner Arbeit habe ich PawHaven, eine Open-Source-Tierschutzplattform, eigenständig konzipiert und entwickelt und dabei End-to-End-Design sowie KI-gestützte Full-Stack-Entwicklung umgesetzt. Diese Erfahrung hat meine Überzeugung bestärkt, dass Softwareentwicklung über das Programmieren hinausgeht und Problemlösung, systemisches Denken und kontinuierliche Verbesserung umfasst. Das Projekt finden Sie auf GitHub: https://github.com/aoda-zhang/PawHaven-FullStack-React-NodeJS

**P3 (3–4 lines, 30–45 words; 25–35 when the A2 sentence applies; see `p3-guidance.md`)**

> {contribution}

**P4 (fixed; relocation city is dynamic)**

> Ich verfüge über eine gültige Arbeitserlaubnis für Deutschland und benötige kein Visum-Sponsoring. Meine Kündigungsfrist beträgt 30 Tage, und ich bin bereit, nach {relocation_city} umzuziehen. Vielen Dank für die Berücksichtigung meiner Bewerbung. Ich freue mich darauf, mit Ihnen zu besprechen, wie ich Ihr Engineering-Team unterstützen kann.

Optional A2 sentence: `Meine Deutschkenntnisse liegen derzeit auf A2-Niveau, und ich verbessere sie aktiv.`

Subject `Bewerbung als {role}` · salutation `Guten Tag {contact_name},` (never
`Herr`/`Frau`) · closing `Mit freundlichen Grüßen` · date `6. Dezember 2026`.

### P1 scope — JD-based responsibility classification

P1 uses a fixed sentence structure. Only the job channel, one responsibility phrase selected from the JD, and the company's business/product context are dynamic. Do not repeat the job title or company name in P1; the role is already shown in the application subject and the company appears in the recipient block.

Classify the JD's actual development responsibilities — never infer the category from the job title alone — and map to exactly one of these three categories:

| Classification | Typical JD responsibilities | Fixed English phrase | Fixed German phrase |
|---|---|---|---|
| Full-stack development | Develop both frontend and backend; deliver features end to end; take features from requirements through release | `end-to-end delivery` | `End-to-End-Bereitstellung` |
| Backend development | Develop backend services or APIs; maintain backend systems; collaborate with frontend developers; develop or maintain microservices | `RESTful backend servers` | `RESTful-Backend-Server` |
| Frontend development | Develop frontend applications; build UI and user interactions; collaborate with backend developers | `frontend applications` | `Frontend-Anwendungen` |

Classification rules:
- Classify by the primary development work described in the responsibilities, not by isolated keywords or the job title.
- Collaboration with the other side does not make the role full-stack: backend work plus frontend-team collaboration remains backend; frontend work plus backend-team collaboration remains frontend.
- Microservices are part of backend development, not a fourth category.
- Choose exactly one category and use its fixed phrase in the letter language. Do not combine categories or invent alternative phrases.
- Full-stack requires evidence of development across both frontend and backend, or explicit end-to-end feature delivery from requirements through release. A generic mention of teamwork or cross-functional collaboration is insufficient.

For `company_business_or_product`, use the employer's verified product, platform or business context. For a recruitment/intermediary company, refer to clients' platforms or products only when the JD explicitly establishes that the role works on client systems; do not infer this from the employer being an agency. German values must be grammatically compatible with the fixed phrase `Ihrer {company_business_or_product}`.

P1 must not include a duplicated job title/company name, technology lists, project evidence, metrics or additional motivation. Keep company-specific interest and detailed value discussion in P3.
- No `I think I would be a good fit` / `Ich denke, ich wäre geeignet`, no “what I
  want next”.
- P2 is immutable: do not select, score, map, rewrite, shorten, omit or tailor
  any part of it based on the JD. The renderer inserts the complete language-
  specific paragraph verbatim. It is not part of JD-alignment evaluation.
- P3 is one company-specific paragraph following Company Context →
  Company-specific Interest → Potential Contribution. Keep research to
  approximately 3–5 minutes: inspect one relevant official company website page
  and the JD context, then stop when there is enough information to write. Do
  not consult the CV, seek additional sources, list technologies, repeat P2
  evidence or invent company pain points. Name the company and include a
  concrete detail that would not survive a company-name swap. See
  `p3-guidance.md` for the lightweight research process and examples.

## Transitions

- P1 → P2: P2 starts with the fixed investment-transaction experience paragraph; no transition
  phrase or JD-specific selection is generated.
- P2 → P3: P3 opens with a concrete company-context detail, then explains the
  specific interest and potential contribution. The transition is created by
  moving from the fixed candidate evidence in P2 to the employer-specific
  context in P3; do not force a technical-value opening.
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
