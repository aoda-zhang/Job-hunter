# Cover letter structure (JD-driven skeleton)

One page, DIN 5008, A4, four paragraphs. The letter is written in the JD's
language: English or German. German: 250–300 words recommended, 220–350
allowed. English: 200–280 words recommended, 200–306 allowed. The layout, not
the word count, is the hard limit: closing and signature must stay inside the
2.0 cm bottom margin.

The argument follows the German cover-letter guidance in JACVault's
[German Cover Letter (Anschreiben)](https://jacvault.de/en/guides/german-cover-letter-anschreiben/):
why this role → why you, with proof → why this company → practical closing.
This is editorial guidance, not a legal or mandatory DIN rule.

## Fixed vs dynamic

| Part | Fixed / dynamic | Rule |
|---|---|---|
| Header, date, margins, signature | fixed | from `cover-letter-personal.json` and config |
| Company, short name, role, city | dynamic | from the JD; role loses `(all genders)` / `(m/f/d)` |
| Salutation | format fixed, name dynamic | `Dear Simon Meyer,` / `Guten Tag Simon Meyer,` (full JD name, no gender title) |
| P1 — why this role | dynamic | evidence-backed opening + concise job-source sentence |
| P2 — why you | fixed evidence + fixed personal project | Manulife evidence by angle, quality statement, and PawHaven in every letter |
| P3 — why this company / what you bring | dynamic | company-specific motivation + role-relevant technical contribution |
| P4 — practical details | fixed | German A2, English, work permit, relocation, notice, interview |

## Paragraph formulas

Both languages share one argument. The fixed skeleton lives in `render.py`;
`{…}` are JSON fields. All dynamic fields are written in the JD's language.

### English (`language: "en"`)

**P1 (2–3 lines, 30–50 words) — why this role**

> {opening} I came across the {role} opening at {company_short} on {source}.

`opening` is one evidence-backed sentence. It should lead with the strongest
match between the candidate's real experience and the role's most important
requirement. Mention 9+ years only when it strengthens the seniority match or
the JD explicitly values experience length. If used, describe it as overall
software-engineering experience, not years in a specific stack or domain unless
the CV supports that. Do not begin with the candidate's name, a generic
application statement, or a list of technologies.

**P2 (6–8 lines, 90–115 words) — why you, with proof**

> At Manulife, {proof 1} {proof 2 / quality statement} {fixed PawHaven paragraph}

The renderer selects the Manulife proof and quality sentence by angle, then
always appends the fixed PawHaven paragraph. PawHaven must remain in every
letter: it demonstrates independent product delivery with React, TypeScript and
NestJS, including frontend, backend services, APIs and real user workflows. Do
not remove it or make it conditional.

**P3 (5–7 lines, 65–90 words) — why this company and what you bring**

> {company_motivation} {contribution}

`company_motivation` explains why this company's actual product, business model
or engineering challenge interests the candidate. It must be grounded in
facts from the saved JD, not generic praise. `contribution` explains how the
candidate's relevant engineering experience can help the team. Do not repeat
P2's achievements or metrics.

**P4 (3–4 lines, 40–55 words) — practical closing**

> English is my working language, and I am currently improving my German (A2 level). I hold a valid German work permit and do not require visa sponsorship. I am willing to relocate to {relocation_city}, and my notice period is 30 days. I would welcome the opportunity to discuss the role in an interview.

Subject `Application as {role}` · salutation `Dear {contact_name},` · closing
`Kind regards` · date in English format.

### German (`language: "de"`)

**P1 (2–3 lines, 30–50 words) — warum diese Stelle**

> {opening} Ich bin auf die Ausschreibung für die Position als {role} bei {company_short} auf {source} aufmerksam geworden.

`opening` is one evidence-backed sentence written naturally in German. It
leads with the strongest real match to the role. Mention 9+ years only when
relevant to the stated seniority/experience requirement, and describe them as
overall experience in software engineering.

**P2 (6–8 lines, 95–120 words) — warum Sie, mit Belegen**

> Bei Manulife {proof 1} {proof 2 / quality statement} {fixed PawHaven paragraph}

The renderer always appends the fixed PawHaven paragraph in German. It must
show the actual product, its React/TypeScript/NestJS implementation, and the
animal-reporting, volunteer-coordination and adoption workflows it supports.

**P3 (5–7 lines, 65–90 words) — warum dieses Unternehmen und Ihr Beitrag**

> {company_motivation} {contribution}

`company_motivation` is a company-specific reason grounded in the saved JD. `contribution` explains the relevant engineering value
the candidate can bring. Avoid generic praise and repetition of P2.

**P4 (3–4 lines, 45–60 words) — praktische Angaben und Abschluss**

> Englisch ist meine Arbeitssprache, und ich verbessere derzeit meine Deutschkenntnisse (A2-Niveau). Ich verfüge über eine gültige Arbeitserlaubnis für Deutschland und benötige kein Visum-Sponsoring. Ich bin bereit, nach {relocation_city} umzuziehen; meine Kündigungsfrist beträgt 30 Tage. Gerne bespreche ich in einem persönlichen Gespräch, wie ich Ihr Team unterstützen kann.

Subject `Bewerbung als {role}` · salutation `Guten Tag {contact_name},` (never
`Herr`/`Frau`) · closing `Mit freundlichen Grüßen` · date
`6. Dezember 2026` (unless an explicit date is supplied).

### Both languages

- `opening` is a complete, evidence-backed sentence, tailored to the role's
  highest-priority requirement. It is not a generic professional summary.
- The concise source sentence is retained in P1:
  `I came across the {role} opening at {company_short} on {source}.`
  For German letters, use the natural German equivalent.
- The source sentence is a standard pattern for job-board channels such as
  LinkedIn or StepStone; adapt the preposition if the source is a referral.
- P2 contains the selected Manulife proof, the fixed quality statement, and
  PawHaven. PawHaven is always included and is not mapped to a JD requirement.
- The fixed PawHaven wording must state that the candidate independently took
  the animal-rescue product from concept through frontend and backend delivery,
  and name the technologies and concrete product workflows it supports.
- P3 is the only paragraph for the company's specific motivation and the
  candidate's forward-looking contribution. It must contain company-specific
  facts and explain a credible connection to the candidate's experience.
- A sentence that still works after swapping the company name is too generic.
- No stack dump, no company encyclopedia, no unsupported skills or metrics.

## Transitions

- P1 → P2: P1 establishes role fit; P2 begins with the concrete Manulife
  evidence, introduced by `At Manulife,` / `Bei Manulife`.
- P2 → P3: move from proven experience to why this company's work matters and
  how the candidate can contribute.
- P3 → P4: move from company-specific value to practical details and interview.

The four paragraphs must read as one argument: role fit → proof → company
motivation/value → logistics.

## Page geometry (DIN 5008 Form B)

| Margin | Value | Enforced by |
|---|---|---|
| left | 2.5 cm | `LEFT` |
| right | 2.0 cm | `RIGHT` |
| top | 4.5 cm letterhead zone (sender block sits in it) | `SENDER_Y` / address field |
| bottom | 2.0 cm minimum | pre-flight check in `render.py` |

The renderer measures the four paragraphs before drawing and raises an error
when the closing and signature would cross the bottom margin; it never lets the
signature slide into the margin. `render.py` also refuses more than one page.
