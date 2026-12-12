---
name: cover-letter
description: Fill the fixed four-paragraph cover-letter template from a small JSON file, in the JD's language (English or German), using fixed P1, P2 and P4 wording with JD-specific P3 content.
---

# Cover Letter

Use this skill whenever the user asks for a cover letter or a cover-letter PDF.

**Language follows the JD.** A German JD gets a German letter, an English JD an
English letter. The CV is never translated. `common.preferredReportLanguage` is
the report language only and never decides the letter language. A JD recorded as
`Other` or `Unknown` falls back to English and the reason is recorded.

One page, four paragraphs. German: 220–300 words recommended, 200–350 allowed. English: 200–280 words recommended, 200–306 allowed. The page geometry is the hard limit: the renderer refuses a letter whose closing and signature would cross the DIN 5008 bottom margin.

This file is the index. Read only the reference the current step needs.

## Workflow

1. **Read the JD** → `references/jd-analysis.md`
   Capture the complete JD (responsibilities, must-have/nice-to-have technical,
   non-technical, domain, conditions, gaps), then rank it. Do not draft before
   this; select 2 requirements to guide P3, while P2 remains fixed.
   Record the JD's dominant language as `English` / `German` / `Other` /
   `Unknown` and copy it from the report row. Save the posting text to
   `<letter dir>/jd.txt` — the alignment gate compares the letter against it.
   If the posting shows `… more` / `Show more` / `Mehr anzeigen`, click it
   before copying.
2. **Research the company and prepare P3** → `references/p3-guidance.md`
   Use the lightweight 3–5 minute process in `references/p3-guidance.md`:
   inspect one relevant page on the official company website, then the relevant
   JD context. Stop when these provide enough information. Build P3 from company
   context, a specific reason for interest and the potential value you could
   contribute. Do not conduct broad company research or consult the CV, list
   specific technologies or repeat P2. Keep the two JD requirements as context
   for relevance; never map them to or use them to select or assess P2.
3. **P2 is fixed** → `references/structure.md`
   The renderer inserts the complete language-specific P2 verbatim. It is
   identical across applications in the same language and never changes based
   on the JD. Do not rewrite, score, map, shorten or omit any part of P2.
4. **Fill the JSON** → `references/fields.md`
   `language`, `jd_language`, `company`, `company_short`, `role`,
   `company_city`, `core_tech`, `source`, `job_channel`, `job_responsibility`,
   `company_business_or_product`, `jd_requires_fluent_german`, `contribution`, `jd_requirements`, `salutation`.
   P2 is supplied entirely by the renderer and must never be generated or modified per application.
   Every free-text value is written in `language`: for `de`, `contribution`
   is German, not English translated by the renderer.
When Discovery's JD review finds a `Message to the Hiring Team` textarea, also create `<letter dir>/message.md` with a shortened 3–5 sentence version of this vacancy's letter in the JD's language. The Apply Skill uses this file for that text field. Do not create it when no message field is present.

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
| P1 — professional positioning + JD responsibility + company context | fixed structure; job channel, one classified JD responsibility and verified company context are dynamic |
| P2 — proof | fixed per language |
| P3 — company-specific interest and potential contribution | dynamic (`contribution`) |
| P4 — practical details | fixed except for the relocation city; A2 sentence is conditional |

P1 uses a fixed sentence structure; job channel, one JD-classified responsibility phrase and verified company business/product context are dynamic. The fixed sentences exist once per language in `scripts/render.py` (`P1`, `P2_FIXED`,
`P4`, `SUBJECT`, `CLOSING`). The A2 sentence is controlled by
`jd_requires_fluent_german`. The checker enforces language consistency.

## Hard rules

- **JD alignment is a checked step, not a claim.** The gate
  (`scripts/alignment.py`) checks that the 2 `jd_requirements` are grounded in
  `jd.txt`, `core_tech` is grounded in the posting, and P3's `contribution`
  reflects the selected requirements. P2 is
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
- **P4 is fixed except for the relocation city.** Include the A2 sentence only when `jd_requires_fluent_german` is `true`.
- **P2 is immutable.** The renderer inserts the complete fixed English or German
  paragraph from `P2_FIXED`. The same language version is used for every
  application. P2 is never selected, scored, mapped to JD requirements, rewritten,
  shortened or tailored. Do not add per-JD proof points or P2 fields to the JSON.
- **`core_tech` is alignment metadata only.** When the JD or role title says
  fullstack / full-stack, keep React, TypeScript and Node.js in `core_tech` for
  the existing alignment gate, even if the posting lists only some of them.
  This field must never be used as a P3 writing input or appear as a technology
  list in P3.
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
- **P3 uses lightweight company research, not exhaustive research or CV matching.** Follow `references/p3-guidance.md`: Company Context → Company-specific Interest → Potential Contribution. Spend approximately 3–5 minutes: inspect one relevant official company website page and the relevant JD context, then stop when there is enough evidence to write. Do not search customer stories, case studies, news or external coverage. Do not read or consult the CV, list specific technologies, or repeat P2's projects, achievements or proof points. `contribution` must name the company and contain concrete company-specific context. A paragraph that still works after swapping the company name fails review.
- **No invented facts.** Do not invent company facts, products, customers,
  market position, business challenges or candidate capabilities. State only
  company information supported by research and contribution claims that can
  be expressed without inventing personal experience.
- **P1 structure is fixed; dynamic content is constrained**: use the approved wording in `references/structure.md`. Classify `job_responsibility` from the JD's actual development responsibilities and select exactly one fixed phrase; follow the classification rules in `references/jd-analysis.md`. Derive `company_business_or_product` from verified company/product context. Do not repeat the job title or company name in P1.
- **Never guess gender.** English: `Dear Simon Meyer,` (full JD name, no title).
  German: `Guten Tag Simon Meyer,` (full JD name, never `Herr`/`Frau`/`Dr.`),
  or `Sehr geehrte Damen und Herren,` when the JD names nobody.
- **German letter shell**: subject `Bewerbung als {role}`, closing
  `Mit freundlichen Grüßen`, and the current date generated by `render.py`; no English leftovers.
- **No unnecessary repetition.** P1 uses the approved 9+ years of experience and React, TypeScript and Node.js positioning. Do not add another stack list to P3; mention individual technologies there only when they directly support the company-specific contribution.
- **Transitions are required**: P1→P2 uses the fixed Manulife opening in P2;
  P2→P3 moves from fixed candidate evidence to company-specific interest and potential contribution; P3→P4 uses the fixed practical paragraph.
- **No encyclopedia sentences** (`X is a European consulting company`).
- Personal facts live in the Git-ignored `cover-letter-personal.json`; never
  rewrite them per application. Company-specific content is researched and expressed in P3's `contribution`.
- One vacancy = one PDF: `<First>_<Last>_Cover_Letter.pdf` next to the JSON, unless the
  JD dictates a filename.

## References

| File | Purpose |
|---|---|
| `references/structure.md` | four-paragraph formulas in both languages, word budgets, transitions |
| `references/jd-analysis.md` | how to extract and rank JD requirements, language capture |
| `references/p3-guidance.md` | company research sources, P3 writing logic and Vestlane / Findr examples |
| `references/fields.md` | JSON fields, example, fixed/dynamic |
| `references/review.md` | mechanical + qualitative JD alignment review |

## Scripts

- `scripts/render.py` — DIN 5008 layout, per-language templates, immutable P2,
  one-page and word-limit enforcement.
- `scripts/ensure_pdf.py` — apply-time check: reuses the existing PDF when it is
  at least as new as `cover-letter.json`, otherwise renders that JSON once and
  prints `reused <pdf>` / `rerendered <pdf>`.
- `scripts/check_letter.py` — language/JD-language match, required fields, word
  count, grammar gate, banned phrases, language purity, previous employers,
  repeated phrases, P1/P3 checks.
- `scripts/grammar.py` — LanguageTool (de-DE / en-US) plus high-precision rules
  for the letter's own language: German collocations, separable verbs, anglicisms
  and English leaks; English agreement slips, clichés and jargon.
- `scripts/alignment.py` — JD ↔ letter relevance: grounded requirements,
  requirement grounding and core stack.
