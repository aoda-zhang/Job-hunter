---
name: cover-letter
description: Generate a JD-driven four-paragraph cover letter in the JD's language (English or German), using verified candidate evidence and company-specific motivation. Personal facts stay fixed; role-fit and company fields are tailored to each vacancy.
---

# Cover Letter

Use this skill whenever the user asks for a cover letter or a cover-letter PDF.

**Language follows the JD.** A German JD gets a German letter, an English JD an
English letter. The CV is never translated. `common.preferredReportLanguage` is
the report language only and never decides the letter language. A JD recorded as
`Other` or `Unknown` falls back to English and the reason is recorded.

One page, four paragraphs. German: 250–300 words recommended, 220–350 allowed. English: 200–280 words recommended, 200–306 allowed. The page geometry is the hard limit: the renderer refuses a letter whose closing and signature would cross the DIN 5008 bottom margin.

This file is the index. Read only the reference the current step needs.

## Workflow

1. **Read the JD** → `references/jd-analysis.md`
   Capture the complete JD (responsibilities, must-have/nice-to-have technical,
   non-technical, domain, conditions, gaps), then rank it. Do not draft before
   this; the one-page letter selects exactly 2 evidence-backed requirements.
   Record the JD's dominant language as `English` / `German` / `Other` /
   `Unknown` and copy it from the report row. Save the posting text to
   `<letter dir>/jd.txt` — the alignment gate compares the letter against it.
2. **Choose the angle** → `references/requirement-angles.md`
   Exactly three: `fullstack`, `frontend`, `ai`. A pure Node.js backend role is
   `fullstack`. Decide from the JD (role title + the two requirements), not from
   keyword presence. Write `angle` to the JSON.
3. **P2 evidence is controlled** → `references/evidence-bank.md`
   The script inserts the angle's Manulife evidence, the fixed quality statement,
   and the fixed PawHaven paragraph. PawHaven is intentionally retained in every
   letter because it demonstrates independent full-stack product delivery with
   React, TypeScript, NestJS, backend services, APIs and real user workflows. Do not write the fixed proof sentences.
4. **Fill the JSON** → `references/fields.md`
   `language`, `jd_language`, `company`, `company_short`, `role`,
   `company_city`, `core_tech`, `source`, `opening`, `company_motivation`,
   `contribution`, `angle`, `jd_requirements`, `requirement_map`, `salutation`.
   `angle` is required; `evidence_ids` and `proof_points` are legacy and ignored.
   Every free-text value is written in `language`: for `de`, `opening`,
   `company_motivation`, `contribution` and `jd_requirements` are written
   naturally in German, not translated by the renderer.
5. **Render** → `references/structure.md` for paragraph formulas and transitions
   ```bash
   python3 .opencode/skills/cover-letter/scripts/render.py <cover-letter.json>
   ```
6. **Preview cases** (manual inspection, no PDF needed):
   ```bash
   python3 .opencode/skills/cover-letter/scripts/preview.py <run-folder> --list
   python3 .opencode/skills/cover-letter/scripts/preview.py <run-folder> --focus ai
   python3 .opencode/skills/cover-letter/scripts/preview.py <run-folder> --focus fullstack|frontend|backend|quality|devops
   python3 .opencode/skills/cover-letter/scripts/preview.py <letter.json>
   ```
   Each case prints company, role, language, evidence pair and the full rendered
   text, using a temporary copy so the original PDF is untouched.
7. **Review** → `references/review.md`
   Run `scripts/check_letter.py`, then read the PDF against the JD. Fix the JSON,
   not the PDF.

## Fixed and dynamic

| Part | Fixed / dynamic |
|---|---|
| Header, date, signature, closing | fixed per language |
| Company, short name, role, city | dynamic |
| P1 — why this role | dynamic, evidence-backed `opening` + job-source sentence |
| P2 — why you | fixed by `angle` + fixed quality statement + fixed PawHaven paragraph |
| P3 — why this company / what you bring | dynamic `company_motivation` + `contribution` |
| P4 — German, visa, relocation, notice, contact | fixed per language |

The fixed sentences exist once per language in `scripts/render.py` (`P1`, `P2_LEAD`,
`P4`, `SUBJECT`, `CLOSING`). A German letter must contain no English fixed
sentence and an English letter no German one; the checker enforces this.

## Hard rules

- **JD alignment is a checked step, not a claim.** `requirement_map` links each
  of the 2 `jd_requirements` to the angle's evidence (`fullstack`/`frontend` map
  both to one bullet, `ai` maps one each). The
  gate (`scripts/alignment.py`) verifies: the requirement is grounded in `jd.txt`
  (≥70% of its content words) and its `jd_quote` is verbatim; the mapped
  evidence clause actually shows the requirement; the mapping is one-to-one and
  uses the angle's 1–2 Manulife ids; `core_tech` appears in the JD; `opening` connects to a selected requirement;
  `company_motivation` is grounded in saved JD facts; and `contribution`
  reuses requirement vocabulary. A missing
  `jd.txt` fails the letter.
- **The letter is machine-checked, not hand-checked.** `check_letter.py` runs
  LanguageTool (de-DE for German, en-US for English) and the matching
  language-pair rule set in `scripts/grammar.py` on the rendered body. Any grammar, punctuation, casing, collocation or
  English-leak finding fails the letter. A missing Java runtime or
  `language_tool_python` also fails — never report a clean letter without the
  gate. If the gate cannot run, install it (`brew install openjdk`,
  `pip install language_tool_python`) instead of skipping the check.
- **Language = JD language.** `language` is `en` or `de` and must equal
  `jd_language` (`English` → `en`, `German` → `de`). Render and check both fail on
  a mismatch. Never send an English letter to a German JD or the reverse.
- **Evidence follows the angle.** `fullstack` → **M1** (`designed and developed reusable investment transaction modules across frontend and backend for a platform serving 3.6M investors and 5,000+ advisers across 5 markets`); `frontend` → **M2** (frontend onboarding migration + Node.js API, 1,000+ customers/month); `ai` → **M1 + M5** (multi-agent Copilot workflow, 3 teams). P2 is fixed in `render.py` and ends with the fixed PawHaven paragraph. Never write the proof text, never 3 Manulife, no Newegg/Hucai.
- **P2 structure.** The renderer inserts the angle's sentences in order, then the
  fixed PawHaven paragraph. English P2 starts with `At Manulife, I …`; German
  starts with `Bei Manulife entwickelte ich …`. PawHaven remains in every letter
  and must describe the actual product, technologies, frontend/backend implementation,
  and user workflows it supports. Avoid generic motivation statements.
- **Fullstack means React + TypeScript + Node.js.** When the JD or the role title
  says fullstack / full-stack, `core_tech` must name all three, even if the posting
  lists only some of them; the alignment gate exempts those three from JD grounding
  in that case.
- **JD source.** Save the posting to `jd.txt`. If the page cannot be fetched,
  reuse another city's JD only when the company and role are confirmed identical;
  otherwise set `jd_unverified` and do not generate.
- **City only.** `company_city` may not contain `region`, `area` or
  `metropolitan`; resolve it to a city (`Cologne, Germany`).
- **PDF freshness.** Re-render before checking; `check_letter.py` fails when the
  PDF is older than the JSON.
- **Do not overwrite an approved letter.** A JSON with `approved: true` is only
  regenerated on explicit user request. Batch runs skip it.
- **One location per company + role.** The same vacancy posted in several cities
  is one application: keep the most popular city (Munich, else Berlin, else
  Hamburg/Frankfurt/Cologne/Stuttgart, else the first) and mark the others
  `duplicate_of`; never apply to a `duplicate_of` letter.
- **P3 is company-specific.** `company_motivation` must explain why the company's
  actual product, business model or engineering problem is interesting, using at
  least two facts grounded in the saved JD. `contribution` then explains how the
  candidate's engineering experience can help; do not repeat P2 achievements.
  The combined P3 must not work unchanged after swapping the company name.
- **No invented facts.** No PostgreSQL, Java, Python, ML research, formal
  mentoring or consulting claims the CV does not support.
- PawHaven is fixed and must not be removed or made conditional: it is concrete
  evidence of independent product delivery across React, TypeScript, NestJS,
  frontend workflows, backend services and APIs. Avoid generic motivation claims.
- **P1 is JD-driven.** Start with one evidence-backed sentence explaining the
  strongest match between the candidate's real experience and the role's most
  important requirement. Do not force `My name is …`, `I am applying for …`,
  or `I am confident …`. Mention 9+ years only when it strengthens the seniority
  match or the JD explicitly values experience length; describe it as overall
  software-engineering experience, never as years in a specific stack/domain
  unless the CV supports that. Follow with the concise source sentence:
  `I came across the {role} opening at {company_short} on {source}.`
- **Never guess gender.** English: `Dear Simon Meyer,` (full JD name, no title).
  German: `Guten Tag Simon Meyer,` (full JD name, never `Herr`/`Frau`/`Dr.`),
  or `Sehr geehrte Damen und Herren,` when the JD names nobody.
- **German letter shell**: subject `Bewerbung als {role}`, closing
  `Mit freundlichen Grüßen`, date `6. Dezember 2026`, no English leftovers.
- **No repetition.** P2 is the fixed proof (results, plus the quality statement); P3 is technical value for the company.
  The same stack list must not appear in P1, P2 and P3.
- **Transitions are required**: P1→P2 moves from role fit to proof introduced by
  `At Manulife,` / `Bei Manulife`; P2→P3 moves from proof to company motivation
  and contribution; P3→P4 moves to the fixed practical paragraph.
- **No encyclopedia sentences** (`X is a European consulting company`).
- Personal facts live in the Git-ignored `cover-letter-personal.json`; never
  rewrite them per application. Role-fit and company-specific content comes from
  `opening`, `company_motivation` and `contribution` in the job JSON.
- One vacancy = one PDF: `Qi_Zhang_Cover_Letter.pdf` next to the JSON, unless the
  JD dictates a filename.

## References

| File | Purpose |
|---|---|
| `references/structure.md` | JD-driven opening, four-paragraph formulas, word budgets, transitions |
| `references/jd-analysis.md` | how to extract and rank JD requirements, language capture |
| `references/requirement-angles.md` | angle → evidence combination → bullet direction (review surface) |
| `references/evidence-bank.md` | M1, M2, M5 with outcomes and cautions; M3/M4 and P1–P3 retired |
| `references/fields.md` | JSON fields, example, fixed/dynamic |
| `references/review.md` | mechanical + qualitative JD alignment review |

## Scripts

- `scripts/render.py` — DIN 5008 layout, per-language templates, fixed P2 by angle,
  one-page and word-limit enforcement.
- `scripts/check_letter.py` — language/JD-language match, required fields, evidence
  ids, word count, grammar gate, banned phrases, language purity, previous
  employers, repeated phrases, rendered evidence.
- `scripts/grammar.py` — LanguageTool (de-DE / en-US) plus high-precision rules
  for the letter's own language: German collocations, separable verbs, anglicisms
  and English leaks; English agreement slips, clichés and jargon.
- `scripts/alignment.py` — JD ↔ letter relevance: grounded requirements, verbatim
  JD quotes, requirement ↔ evidence mapping, core stack, role-fit opening and company-motivation grounding.
