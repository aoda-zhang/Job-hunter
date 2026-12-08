---
name: cover-letter
description: Fill the fixed four-paragraph cover-letter template from a small JSON file, in the JD's language (English or German), using a fixed P2 and JD-specific P1/P3 content. Personal facts stay fixed; only company/JD fields change.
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
   this; select 2 requirements to guide P3, while P2 remains fixed.
   Record the JD's dominant language as `English` / `German` / `Other` /
   `Unknown` and copy it from the report row. Save the posting text to
   `<letter dir>/jd.txt` — the alignment gate compares the letter against it.
2. **Select P3 requirements** → `references/jd-analysis.md`
   Select 2 JD requirements that inform the company-specific technical
   contribution. Do not map them to P2 or use them to select or assess P2.
3. **P2 is fixed** → `references/structure.md`
   The renderer inserts the complete language-specific P2 verbatim. It is
   identical across applications in the same language and never changes based
   on the JD. Do not rewrite, score, map, shorten or omit any part of P2.
4. **Fill the JSON** → `references/fields.md`
   `language`, `jd_language`, `company`, `company_short`, `role`,
   `company_city`, `core_tech`, `source`, `jd_requires_fluent_german`, `company_business_or_product`,
   `relevance_to_my_experience`,
   `contribution`, `jd_requirements`, `salutation`.
   P2 is supplied entirely by the renderer and must never be generated or modified per application.
   Every free-text value is written in `language`: for `de` the
   `company_business_or_product`, `relevance_to_my_experience` and
   `contribution` are German, not English
   translated by the renderer.
5. **Render** → `references/structure.md` for paragraph formulas and transitions
   ```bash
   python3 .opencode/skills/cover-letter/scripts/render.py <cover-letter.json>
   ```
6. **Preview cases** (manual inspection, no PDF needed):
   ```bash
   python3 .opencode/skills/cover-letter/scripts/preview.py <run-folder> --list
   python3 .opencode/skills/cover-letter/scripts/preview.py <letter.json>
   ```
   Each case prints company, role, language and the full rendered text, using
   a temporary copy so the original PDF is untouched.
7. **Review** → `references/review.md`
   Run `scripts/check_letter.py`, then read the PDF against the JD. Fix the JSON,
   not the PDF.

## Fixed and dynamic

| Part | Fixed / dynamic |
|---|---|
| Header, date, signature, closing | fixed per language |
| Company, short name, role, city | dynamic |
| P1 — experience + role + company relevance | fixed opening/source sentence; dynamic role, company, channel, business/product and experience connection |
| P2 — proof | fixed per language |
| P3 — technical value | dynamic (`contribution`) |
| P4 — practical details | fixed per language, with one JD-triggered German-level sentence |

The fixed sentences exist once per language in `scripts/render.py` (`P1`, `P2_FIXED`,
`P4`, `SUBJECT`, `CLOSING`). P4's A2 sentence is included only when the JD explicitly
requires fluent German. A German letter must contain no English fixed sentence and
an English letter no German one; the checker enforces this.

## Hard rules

- **JD alignment is a checked step, not a claim.** The gate
  (`scripts/alignment.py`) checks that the 2 `jd_requirements` are grounded in
  `jd.txt`, `core_tech` and `company_business_or_product` are grounded in the
  posting, and P3's `contribution` reflects the selected requirements. P2 is
  explicitly excluded from JD-alignment checks. A missing `jd.txt` fails the letter.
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
- **P4 is fixed.** Work authorization, no visa sponsorship, 30-day notice, relocation to the vacancy-specific city, interview closing and thanks are fixed. Do not mention English proficiency or WhatsApp. Add the A2 German sentence only when the JD explicitly requires fluent German (for example, “fluent German”, “fließende Deutschkenntnisse” or “verhandlungssicheres Deutsch”); a general mention of German or a lower/intermediate level requirement does not trigger it. Set `jd_requires_fluent_german` accordingly from the JD; default to `false` when no explicit fluent-level requirement exists.
- **P2 is immutable.** The renderer inserts the complete fixed English or German
  paragraph from `P2_FIXED`. The same language version is used for every
  application. P2 is never selected, scored, mapped to JD requirements, rewritten,
  shortened or tailored. Do not add per-JD proof points or P2 fields to the JSON.
- **Fullstack means React + TypeScript + Node.js.** When the JD or the role title
  says fullstack / full-stack, `core_tech` must name all three for P3 technical
  context, even if the posting lists only some of them; the alignment gate exempts
  those three from JD grounding in that case.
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
- **P3 is company-specific, not a generic value statement.** `contribution` must name the company (`company_short`) and use at least two JD-specific business/domain terms (for example `Multibanking`, `Instandhaltungssoftware`, `Shopify-Themes`, `subcontractor management`). A P3 that still works after swapping the company name fails `check_letter.py`.
- **No invented facts.** No PostgreSQL, Java, Python, ML research, formal
  mentoring or consulting claims the CV does not support.
- **P1 opening**: state overall software-engineering experience and full-stack development in the current role without naming the current employer. Keep the source sentence concise. Generate the company business/product and its connection to the candidate's actual experience dynamically. Use the three healthcare, internet/SaaS and financial-technology examples in `references/structure.md` as reference patterns, not fixed choices. Aim for 3–8 words for `company_business_or_product` and 12–25 words for `relevance_to_my_experience`; the latter is a guideline, not a hard limit. Do not default to financial technology or invent industry experience. **P1 is not a proof paragraph:** do not add named projects/employers, specific project responsibilities, implementation details, metrics, quantified outcomes, named technologies, frameworks or stack lists. Keep the connection at the level of broad professional experience and company business relevance. Leave concrete proof to P2 and the company-specific technical contribution to P3.
- **Never guess gender.** English: `Dear Simon Meyer,` (full JD name, no title).
  German: `Guten Tag Simon Meyer,` (full JD name, never `Herr`/`Frau`/`Dr.`),
  or `Sehr geehrte Damen und Herren,` when the JD names nobody.
- **German letter shell**: subject `Bewerbung als {role}`, closing
  `Mit freundlichen Grüßen`, date `6. Dezember 2026`, no English leftovers.
- **No repetition.** P2 is fixed and does not change by application; P3 is the
  technical value for the company. Do not repeat the same stack list in P1/P2/P3.
- **Transitions are required**: P1→P2 uses the fixed Manulife opening in P2;
  P2→P3 uses the company-specific technical-value sentence; P3→P4 uses the
  fixed practical paragraph.
- **No encyclopedia sentences** (`X is a European consulting company`).
- Personal facts live in the Git-ignored `cover-letter-personal.json`; never
  rewrite them per application. Company content comes from `company_business_or_product` and
  `relevance_to_my_experience` in the job JSON, not from a per-company override.
- One vacancy = one PDF: `Qi_Zhang_Cover_Letter.pdf` next to the JSON, unless the
  JD dictates a filename.

## References

| File | Purpose |
|---|---|
| `references/structure.md` | four-paragraph formulas in both languages, word budgets, transitions |
| `references/jd-analysis.md` | how to extract and rank JD requirements, language capture |
| `references/fields.md` | JSON fields, example, fixed/dynamic |
| `references/review.md` | mechanical + qualitative JD alignment review |

## Scripts

- `scripts/render.py` — DIN 5008 layout, per-language templates, immutable P2,
  one-page and word-limit enforcement.
- `scripts/check_letter.py` — language/JD-language match, required fields, word
  count, grammar gate, banned phrases, language purity, previous employers,
  repeated phrases, P1/P3 checks.
- `scripts/grammar.py` — LanguageTool (de-DE / en-US) plus high-precision rules
  for the letter's own language: German collocations, separable verbs, anglicisms
  and English leaks; English agreement slips, clichés and jargon.
- `scripts/alignment.py` — JD ↔ letter relevance: grounded requirements, verbatim
  requirement grounding, core stack and `company_business_or_product`
  grounding.
