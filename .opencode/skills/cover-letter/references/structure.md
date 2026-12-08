# Cover letter structure (fixed skeleton)

One page, DIN 5008, A4, four paragraphs. The letter is written in the JD's
language: English or German. German: 250–300 words recommended, 220–350
allowed. English: 200–280 words recommended, 200–300 allowed. The layout, not the word
count, is the hard limit: closing and signature must stay inside the 2.0 cm
bottom margin. The header, P2, P4 base paragraph and closing are fixed per language. P2 is identical across all applications in the same language; only P1 and P3 contain company- and JD-specific content. P4 has one optional German-level sentence controlled only by an explicit fluent-German requirement in the JD.

## Fixed vs dynamic

| Part | Fixed / dynamic | Rule |
|---|---|---|
| Header, date, margins, signature | fixed | from `cover-letter-personal.json` and config |
| Company, short name, role, city | dynamic | from the JD; role loses `(all genders)` / `(m/f/d)` |
| Salutation | format fixed, name dynamic | `Dear Simon Meyer,` / `Guten Tag Simon Meyer,` (full JD name, no gender title) |
| P1 — experience + role + company relevance | fixed opening/source sentence; dynamic role, company, channel, business/product and experience connection |
| P2 — proof | fixed per language | The complete Manulife, AI workflow and PawHaven paragraph is inserted verbatim and is never tailored to or evaluated against the JD |
| P3 — technical value | dynamic | what your engineering approach brings to the company |
| P4 — practical details | fixed, with one JD-triggered sentence | Work permit, 30-day notice, relocation to Germany, interview closing and thanks are fixed. Mention German A2 only when the JD explicitly requires fluent German. Never mention English proficiency. |

## Paragraph formulas

Both languages share one structure. The fixed skeleton lives in `render.py`;
`{…}` are the JSON fields. All dynamic fields are written in the letter language.

### English (`language: "en"`)

**P1 (3–4 lines, 50–70 words)**

> With over {years_experience} years of experience in software engineering, including full-stack development in my current role, I bring a strong background in building enterprise applications. I came across the {role} opening at {company_short} on {source}. Your work on {company_business_or_product} particularly interests me because {relevance_to_my_experience}.

**P2 (fixed, approximately 115 words)**

> Over the past five years, I have contributed to the end-to-end delivery of core investment transaction capabilities, designing and developing reusable modules across React frontends and Node.js backends for a platform serving millions of investors and advisers across 5 markets. I also built a multi-agent AI engineering workflow powered by GitHub Copilot, integrating AI into the software development lifecycle from requirements analysis to feature delivery. The workflow was subsequently adopted by 3 engineering teams. Outside of work, I independently designed and built PawHaven, an open-source animal rescue platform, applying end-to-end design and AI-assisted full-stack development. It reinforced my belief in software engineering beyond coding: problem-solving, systems thinking, and continuous improvement. You can explore the project on GitHub: https://github.com/aoda-zhang/PawHaven-FullStack-React-NodeJS

**P3 (5–6 lines, 60–80 words)**

> {contribution}

**P4 (fixed; add the German sentence only when the JD explicitly requires fluent German)**

> I have a valid work permit for Germany and do not require visa sponsorship. My notice period is 30 days, and I am willing to relocate to {relocation_city}. I look forward to discussing the opportunity with you in an interview. Thank you for your time and consideration.

Optional sentence, included only when `jd_requires_fluent_german` is `true`: `My German is currently at A2 level, and I am actively improving it.`

Subject `Application as {role}` · salutation `Dear {contact_name},` · closing
`Kind regards` · date `6 December 2026`.

### German (`language: "de"`)

**P1 (3–4 lines, 55–75 words)**

> Mit über {years_experience} Jahren Erfahrung in der Softwareentwicklung, einschließlich Full-Stack-Entwicklung in meiner aktuellen Position, bringe ich fundierte Erfahrung in der Entwicklung von Enterprise-Anwendungen mit. Ich bin auf die Stelle als {role} bei {company_short} auf {source} aufmerksam geworden. Ihre Arbeit an {company_business_or_product} interessiert mich besonders, weil {relevance_to_my_experience}.

**P2 (fixed, German equivalent)**

> In den vergangenen fünf Jahren habe ich zur End-to-End-Bereitstellung zentraler Investment-Transaktionsfunktionen beigetragen und wiederverwendbare Module für React-Frontends und Node.js-Backends einer Plattform entwickelt, die Millionen von Anlegern und Beratern in 5 Märkten bedient. Außerdem habe ich einen Multi-Agenten-Workflow für KI-gestütztes Engineering mit GitHub Copilot aufgebaut, der KI in den Softwareentwicklungszyklus integriert – von der Anforderungsanalyse bis zur Bereitstellung von Features. Der Workflow wurde anschließend von 3 Engineering-Teams übernommen. Neben meiner Arbeit habe ich PawHaven, eine Open-Source-Tierschutzplattform, eigenständig konzipiert und entwickelt und dabei End-to-End-Design sowie KI-gestützte Full-Stack-Entwicklung umgesetzt. Diese Erfahrung hat meine Überzeugung bestärkt, dass Softwareentwicklung über das Programmieren hinausgeht und Problemlösung, systemisches Denken und kontinuierliche Verbesserung umfasst. Das Projekt finden Sie auf GitHub: https://github.com/aoda-zhang/PawHaven-FullStack-React-NodeJS

**P3 (5–6 lines, 65–85 words)**

> {contribution}

**P4 (fixed; add the German sentence only when the JD explicitly requires fluent German)**

> Ich verfüge über eine gültige Arbeitserlaubnis für Deutschland und benötige kein Visum-Sponsoring. Meine Kündigungsfrist beträgt 30 Tage, und ich bin bereit, nach {relocation_city} umzuziehen. Ich freue mich darauf, die Möglichkeit in einem Vorstellungsgespräch mit Ihnen zu besprechen. Vielen Dank für Ihre Zeit und die Berücksichtigung meiner Bewerbung.

Optional sentence, included only when `jd_requires_fluent_german` is `true`: `Meine Deutschkenntnisse liegen derzeit auf A2-Niveau, und ich verbessere sie aktiv.`

Subject `Bewerbung als {role}` · salutation `Guten Tag {contact_name},` (never
`Herr`/`Frau`) · closing `Mit freundlichen Grüßen` · date `6. Dezember 2026`.

### P1 scope — background and relevance, not proof

P1 establishes the candidate's broad professional background and the initial connection to the company and role. It is not a place to prove that connection with project details. Keep the existing opening and source sentences concise. The dynamic relevance sentence may describe a broad, authentic connection to the company's business or problem space, but must not introduce:

- named employers or projects;
- specific project responsibilities, implementation details or achievements;
- metrics, customer counts, platform scale or quantified outcomes;
- named technologies, frameworks, libraries or a technology-stack list.

Do not insert `core_tech` into P1 or P2. P2 is fixed; use those technologies in P3 only when they support the company-specific technical contribution. Broad experience areas such as scalable web applications, user-focused digital products or financial technology platforms are acceptable when they genuinely describe the candidate's experience; do not turn them into project claims.

### Both languages

- `company_business_or_product` briefly names the company's actual product, service or business area, grounded in the JD. Aim for 3–8 words.
- `relevance_to_my_experience` explains the authentic connection to the candidate's actual experience. Aim for 12–25 words; this is a guide, not a rigid limit. Adapt it to the company and role. Never hardcode financial technology for non-fintech companies.
- Keep the complete third sentence concise (usually around 25–40 words). Do not add claims that are not supported by the CV.

#### Reference examples for the third sentence

**Healthcare**

> Your work on {company_business_or_product} particularly interests me because it involves building reliable software solutions that can make a meaningful difference in people's lives.

**Internet / SaaS**

> Your work on {company_business_or_product} particularly interests me because it aligns with my experience in building scalable web applications and user-focused digital products.

**Financial technology**

> Your work on {company_business_or_product} particularly interests me because it closely aligns with my experience in developing financial technology platforms and investment solutions.

These are reference patterns, not fixed choices. Select and adapt the relevance statement to the employer's real business and the candidate's verifiable experience.
- No `I think I would be a good fit` / `Ich denke, ich wäre geeignet`, no “what I
  want next”.
- P2 is immutable: do not select, score, map, rewrite, shorten, omit or tailor
  any part of it based on the JD. The renderer inserts the complete language-
  specific paragraph verbatim. It is not part of JD-alignment evaluation.
- P3 is one technical-value paragraph: your end-to-end engineering approach and
  how it helps the company's client projects. It must name the company and at
  least two JD-specific business/domain facts; a paragraph that still works
  after replacing the company name fails the check. No company encyclopedia
  (experts, cities, founding year); no repeated numbers from P2.

## Transitions

- P1 → P2: P2 starts with the fixed Manulife experience paragraph; no transition
  phrase or JD-specific selection is generated.
- P2 → P3: P3 starts with the technical-value sentence (`I would bring to …` /
  `Ich bringe … mit`), moving from the fixed professional background to the
  value you would contribute to this company.
- P3 → P4: the fixed practical paragraph starts with work authorization; it contains no language statement unless the JD explicitly requires fluent German.

The four paragraphs must read as one argument: motivation → proof → value →
logistics. A paragraph that works after swapping the company name is too generic.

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
