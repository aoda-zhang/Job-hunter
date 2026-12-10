# Cover letter structure

One-page A4 letter in DIN 5008 format, written in the JD's language. Use four
paragraphs. Word budgets: German 220–300 recommended (200–350 allowed);
English 200–280 recommended (200–306 allowed). The renderer enforces the
actual page and word limits.

## Fixed vs dynamic

| Part | Rule |
|---|---|
| Header, date, margins, signature | Fixed by the personal data and renderer |
| Company, role, city, salutation | Dynamic; use the JD details and the formats below |
| P1 | Fixed sentence structure; job channel, one JD-classified responsibility phrase and verified company business/product context are dynamic |
| P2 | Fixed per language; inserted verbatim and identical across applications |
| P3 | Dynamic; company-specific interest and potential contribution |
| P4 | Fixed; relocation city is dynamic and the A2 sentence is conditional |

## Paragraph formulas

The fixed text is implemented in `scripts/render.py`. Keep this reference
synchronized with the renderer. Write every dynamic value in the letter
language.

### English (`language: "en"`)

**P1**

> I came across the position on {job_channel}. As a Senior Software Engineer with 9 years of experience in full-stack development, I’d like to take care of your {job_responsibility} and contribute to the sustainable success of your {company_business_or_product}.

**P2 — fixed**

> At Manulife, I deliver core investment transaction modules end-to-end using React and Node.js for a platform serving millions of investors and advisers across 5 markets. Alongside this, I built a multi-agent engineering workflow powered by GitHub Copilot, integrating AI into the software development lifecycle. 3 teams subsequently adopted the workflow. Outside of work, I independently designed and built an open-source animal rescue platform end-to-end. So, I bring a profound understanding of the entire delivery pipeline and of scalable products. I put a strong emphasis on clean code, and I enjoy working in teams and pushing myself to get better every day.

**P3 — 60–85 words; 60–75 when the A2 sentence applies**

> {contribution}

**P4**

> I have a valid work permit for Germany and do not require visa sponsorship. My notice period is 30 days, and I am willing to relocate to {relocation_city}. Thank you for considering my application. I would be happy to discuss how I can contribute to your engineering team.

When applicable, insert: `My German is currently at A2 level, and I am actively improving it.`

Subject: `Application as {role}` · Salutation: `Dear {contact_name},` ·
Closing: `Kind regards` · Date: `6 December 2026`.

### German (`language: "de"`)

**P1**

> Ich bin über {job_channel} auf die Stelle aufmerksam geworden. Als Senior Software Engineer mit 9 Jahren Erfahrung in der Full-Stack-Entwicklung möchte ich mich um Ihre {job_responsibility} kümmern und zum nachhaltigen Erfolg Ihrer {company_business_or_product} beitragen.

**P2 — fixed**

> Bei Manulife entwickle und liefere ich mit React und Node.js zentrale Investment-Transaktionsmodule für eine Plattform, die Millionen von Anlegern und Beratern in 5 Märkten bedient – von Anfang bis Ende. Parallel dazu habe ich einen Multi-Agenten-Workflow auf Basis von GitHub Copilot entwickelt, der KI in den gesamten Softwareentwicklungszyklus integriert. Drei Teams haben den Workflow anschließend übernommen. Neben meiner Arbeit habe ich eigenständig eine Open-Source-Plattform zur Tierrettung von der Konzeption bis zur Umsetzung entwickelt. Damit bringe ich ein fundiertes Verständnis für den gesamten Softwarebereitstellungsprozess und skalierbare Produkte mit. Ich lege großen Wert auf sauberen Code, arbeite gerne im Team und strebe danach, mich jeden Tag weiterzuentwickeln.

**P3 — 30–45 words; 25–35 when the A2 sentence applies**

> {contribution}

**P4**

> Ich verfüge über eine gültige Arbeitserlaubnis für Deutschland und benötige kein Visum-Sponsoring. Meine Kündigungsfrist beträgt 30 Tage, und ich bin bereit, nach {relocation_city} umzuziehen. Vielen Dank für die Berücksichtigung meiner Bewerbung. Ich freue mich darauf, mit Ihnen zu besprechen, wie ich Ihr Engineering-Team unterstützen kann.

Wenn zutreffend, einfügen: `Meine Deutschkenntnisse liegen derzeit auf A2-Niveau, und ich verbessere sie aktiv.`

Betreff: `Bewerbung als {role}` · Anrede: `Guten Tag {contact_name},`
(ohne `Herr`/`Frau`) · Grußformel: `Mit freundlichen Grüßen` ·
Datum: `6. Dezember 2026`.

## Structural constraints

- **P1:** Do not repeat the job title or company name; both already appear in
  the subject/recipient block. Use exactly one responsibility phrase and the
  verified company context. Follow the classification in
  `references/jd-analysis.md`; ensure the German business/product value fits
  grammatically after `Ihrer`.
- **P2:** Never select, score, map, rewrite, shorten, omit or tailor it to the
  JD. The renderer inserts the complete language-specific paragraph verbatim.
- **P3:** Keep it company-specific and follow
  `references/p3-guidance.md`. Do not duplicate its research or writing rules
  here.
- **P4:** Keep the practical details fixed; only the relocation city varies.
  Include the A2 sentence only when fluent German is explicitly required.

The paragraphs should read as one progression: professional positioning →
fixed candidate evidence → company-specific interest and contribution →
practical details. P3 provides the transition from the fixed evidence in P2 to
the employer-specific context; do not add a separate transition sentence.
