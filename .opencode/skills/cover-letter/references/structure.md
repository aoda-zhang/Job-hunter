# Cover letter structure (fixed skeleton)

One page, DIN 5008, A4, four paragraphs. The letter is written in the JD's
language: English or German. German: 250–300 words recommended, 220–350
allowed. English: 200–280 words recommended, 200–300 allowed. The layout, not the word
count, is the hard limit: closing and signature must stay inside the 2.0 cm
bottom margin. The header, the
final paragraph and the closing are fixed per language; the company-specific
content, the two Manulife proof points and the fixed PawHaven sentence change.

## Fixed vs dynamic

| Part | Fixed / dynamic | Rule |
|---|---|---|
| Header, date, margins, signature | fixed | from `cover-letter-personal.json` and config |
| Company, short name, role, city | dynamic | from the JD; role loses `(all genders)` / `(m/f/d)` |
| Salutation | format fixed, name dynamic | `Dear Simon Meyer,` / `Guten Tag Simon Meyer,` (full JD name, no gender title) |
| P1 — experience + role + company relevance | fixed opening/source sentence; dynamic role, company, channel, business/product and experience connection |
| P2 — proof | dynamic + fixed | 2 Manulife proof points with results; P2 ends with the fixed PawHaven sentence (with GitHub link) |
| P3 — technical value | dynamic | what your engineering approach brings to the company |
| P4 — practical details | fixed | German A2, English, work permit, relocation, notice, interview, thanks |

## Paragraph formulas

Both languages share one structure. The fixed skeleton lives in `render.py`;
`{…}` are the JSON fields. All dynamic fields are written in the letter language.

### English (`language: "en"`)

**P1 (3–4 lines, 50–70 words)**

> With over {years_experience} years of experience in software engineering, including full-stack development in my current role, I bring a strong background in building enterprise applications. I came across the {role} opening at {company_short} on {source}. Your work on {company_business_or_product} particularly interests me because {relevance_to_my_experience}.

**P2 (5–6 lines, 70–90 words)**

> During the past five years, {proof 1} {proof 2} {proof 3}

**P3 (5–6 lines, 60–80 words)**

> {contribution}

**P4 (3–4 lines, 50–65 words)** — fixed

> My German is at A2 and improving, and my working language is English. I can provide my own visa/work permit for Germany and do not require visa sponsorship. I am ready to relocate to {relocation_city}, and my notice period is 30 days. I would be glad to discuss how I can contribute to your client projects in an interview. You can reach me via WhatsApp or email using the contact details provided above. Thank you for your time and consideration.

Subject `Application as {role}` · salutation `Dear {contact_name},` · closing
`Kind regards` · date `6 December 2026`.

### German (`language: "de"`)

**P1 (3–4 lines, 55–75 words)**

> Mit über {years_experience} Jahren Erfahrung in der Softwareentwicklung, einschließlich Full-Stack-Entwicklung in meiner aktuellen Position, bringe ich fundierte Erfahrung in der Entwicklung von Enterprise-Anwendungen mit. Ich bin auf die Stelle als {role} bei {company_short} auf {source} aufmerksam geworden. Ihre Arbeit an {company_business_or_product} interessiert mich besonders, weil {relevance_to_my_experience}.

**P2 (5–6 lines, 75–95 words)**

> In den vergangenen fünf Jahren {proof 1} {proof 2} {proof 3}

**P3 (5–6 lines, 65–85 words)**

> {contribution}

**P4 (3–4 lines, 50–65 words)** — fixed

> Mein Deutsch ist auf A2-Niveau, und ich verbessere es kontinuierlich; meine Arbeitssprache ist Englisch. Ich kann meinen eigenen Aufenthaltstitel mit Arbeitserlaubnis für Deutschland vorlegen und bin nicht auf ein Visa-Sponsoring angewiesen. Ich bin bereit, nach {relocation_city} umzuziehen; meine Kündigungsfrist beträgt 30 Tage. Gerne bespreche ich in einem Gespräch, wie ich zu Ihren Kundenprojekten beitragen kann. Sie erreichen mich per WhatsApp oder E-Mail über die oben genannten Kontaktdaten. Vielen Dank für Ihre Zeit und die Berücksichtigung meiner Bewerbung.

Subject `Bewerbung als {role}` · salutation `Guten Tag {contact_name},` (never
`Herr`/`Frau`) · closing `Mit freundlichen Grüßen` · date `6. Dezember 2026`.

### P1 scope — background and relevance, not proof

P1 establishes the candidate's broad professional background and the initial connection to the company and role. It is not a place to prove that connection with project details. Keep the existing opening and source sentences concise. The dynamic relevance sentence may describe a broad, authentic connection to the company's business or problem space, but must not introduce:

- named employers or projects;
- specific project responsibilities, implementation details or achievements;
- metrics, customer counts, platform scale or quantified outcomes;
- named technologies, frameworks, libraries or a technology-stack list.

Do not insert `core_tech` into P1. Those details belong in the evidence paragraph (P2) or the company-specific technical-value paragraph (P3), where they serve a clear purpose. Broad experience areas such as scalable web applications, user-focused digital products or financial technology platforms are acceptable when they genuinely describe the candidate's experience; do not turn them into project claims.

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
- P2: 2 Manulife proof points, each with a result, then the fixed PawHaven
  sentence (with GitHub link); no skills list, no stack dump.
- PawHaven is labelled `Outside work` / `personal` / `open-source` (German:
  `Neben meiner Arbeit` / `persönlich` / `Open-Source`).
- The 2 proof points answer the 2 `jd_requirements`; the fixed PawHaven sentence
  closes P2 and is not mapped to a requirement.
- P3 is one technical-value paragraph: your end-to-end engineering approach and
  how it helps the company's client projects. It must name the company and at
  least two JD-specific business/domain facts; a paragraph that still works
  after replacing the company name fails the check. No company encyclopedia
  (experts, cities, founding year); no repeated numbers from P2.

## Transitions

- P1 → P2: the fixed lead `During the past five years,` / `In den vergangenen
  fünf Jahren` continues from the overall experience stated in P1.
- P2 → P3: start P3 with the technical-value sentence (`I would bring to …` /
  `Ich bringe … mit`), which moves from proof to what you would contribute.
- P3 → P4: the fixed practical paragraph starts with the language/visa details.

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
