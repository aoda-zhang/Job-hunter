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
   If the posting shows `… more` / `Show more` / `Mehr anzeigen`, click it
   before copying.
2. **Research and prepare hybrid P3** → `references/p3-guidance.md`
   Follow its exact three-sentence structure: immutable language-specific
   Foundation + dynamic Company Alignment + dynamic Potential Contribution.
   Build the fixed A/B/C capability anchors from P2, then select one or two
   using official company research and JD responsibilities. P2 remains verbatim
   in the renderer; P3 may use its capability mapping but must never repeat its
   employers, projects, metrics, achievements or technical proof. Record anchor
   selection and evidence in `p3_review`. Review P3 semantically against P2,
   official company evidence and the JD; regenerate P3 only when it fails.
3. **P2 is fixed** → `references/structure.md`
   The renderer inserts the complete language-specific P2 verbatim. It is
   identical across applications in the same language and never changes based
   on the JD. Do not rewrite, score against the JD, shorten or omit P2. The
   separate A/B/C anchor definitions are derived from P2 and selected for P3.
4. **Fill the JSON** → `references/fields.md`
   `language`, `jd_language`, `company`, `company_short`, `role`,
   `company_city`, `core_tech`, `source`, `jd_requires_fluent_german`,
   `contribution`, `jd_requirements`, `salutation`.
   P2 is supplied entirely by the renderer and must never be generated or modified per application. The A/B/C capability anchors are fixed definitions derived from P2; selecting one or two anchors for P3 does not modify or tailor P2.
   Every free-text value is written in `language`: for `de`, `contribution`
   is German, not English translated by the renderer. Set `p3_version` to
   `hybrid_v1` and populate the required `p3_review` metadata.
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
| P1 — role + professional positioning | fixed wording; only role, company and job source are dynamic |
| P2 — proof | fixed per language |
| P3 — fixed Foundation + dynamic company alignment and contribution | hybrid (`contribution` + `p3_review`) |
| P4 — practical details | fixed except for the relocation city; A2 sentence is conditional |

P1 uses fixed professional-positioning wording; only the role, company and source are dynamic. The fixed sentences exist once per language in `scripts/render.py` (`P1`, `P2_FIXED`,
`P4`, `SUBJECT`, `CLOSING`). The A2 sentence is controlled by
`jd_requires_fluent_german`. The checker enforces language consistency.

## Hard rules

- **JD alignment is a checked step, not a claim.** The gate
  (`scripts/alignment.py`) checks that the 2 `jd_requirements` are grounded in
  `jd.txt`, `core_tech` is grounded in the posting, and `p3_review.jd_role_evidence`
  is an exact excerpt from the JD. It does not treat keyword overlap as semantic
  proof of P3 quality. P2 itself is not scored against the JD. A missing `jd.txt`
  fails the letter.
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
  application. P2 itself is never selected, scored against JD requirements,
  rewritten, shortened or tailored. The fixed A/B/C capability definitions are
  derived from P2; only those anchors may be selected for P3. Do not add per-JD
  proof points or rewrite any P2 wording.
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
- **P3 uses hybrid generation.** Follow `references/p3-guidance.md`: exact fixed Foundation + dynamic Company Alignment + dynamic Potential Contribution. Select one or two P2-derived capability anchors (A/B/C) using verified company context and JD responsibilities. Use one relevant official company page and the JD; stop after 3–5 minutes. Do not repeat P2 employers, projects, achievements, metrics or technical proof. `contribution` must name the company, explain genuine interest in a verified detail and state a role-relevant potential contribution. Require `p3_version: hybrid_v1` and complete `p3_review` metadata. A paragraph that still works after swapping the company name fails review.
- **No invented facts.** Do not invent company facts, products, customers,
  market position, business challenges or candidate capabilities. State only
  company information supported by research and contribution claims that can
  be expressed without inventing personal experience.
- **P1 professional positioning is fixed**: use the approved three-sentence wording in `references/structure.md`. Only `role`, `company_short` and `source` are dynamic. Do not generate company-specific motivation or add project details, metrics or extra claims to P1; company-specific motivation and value belong in P3.
- **Never guess gender.** English: `Dear Simon Meyer,` (full JD name, no title).
  German: `Guten Tag Simon Meyer,` (full JD name, never `Herr`/`Frau`/`Dr.`),
  or `Sehr geehrte Damen und Herren,` when the JD names nobody.
- **German letter shell**: subject `Bewerbung als {role}`, closing
  `Mit freundlichen Grüßen`, date `6. Dezember 2026`, no English leftovers.
- **No unnecessary repetition.** P1 uses the approved 9+ years of experience and React, TypeScript and Node.js positioning. Do not add a technology list or specific technical claims to P3; keep contribution at product, workflow, customer or engineering value level.
- **Transitions are required**: P1→P2 uses the fixed Manulife opening in P2;
  P2→P3 moves from fixed candidate evidence to the immutable Foundation, then
  company-specific interest and potential contribution; P3→P4 uses the fixed
  practical paragraph.
- **No encyclopedia sentences** (`X is a European consulting company`).
- Personal facts live in the Git-ignored `cover-letter-personal.json`; never
  rewrite them per application. Company-specific content is researched and expressed in P3's `contribution`.
- One vacancy = one PDF: `Qi_Zhang_Cover_Letter.pdf` next to the JSON, unless the
  JD dictates a filename.

## References

| File | Purpose |
|---|---|
| `references/structure.md` | four-paragraph formulas in both languages, word budgets, transitions |
| `references/jd-analysis.md` | how to extract and rank JD requirements, language capture |
| `references/p3-guidance.md` | company research, hybrid P3 structure, capability anchors and quality gates |
| `references/fields.md` | JSON fields, example, fixed/dynamic |
| `references/review.md` | mechanical + qualitative JD alignment review |

## Scripts

- `scripts/render.py` — DIN 5008 layout, per-language templates, immutable P2,
  one-page and word-limit enforcement.
- `scripts/check_letter.py` — language/JD-language match, required fields, word
  count, grammar gate, banned phrases, language purity, previous employers,
  repeated phrases, P1/P3 checks.
- `scripts/p3_validation.py` — immutable P3 Foundation, anchor metadata, evidence provenance and anti-repetition checks.
- `scripts/grammar.py` — LanguageTool (de-DE / en-US) plus high-precision rules
  for the letter's own language: German collocations, separable verbs, anglicisms
  and English leaks; English agreement slips, clichés and jargon.
- `scripts/alignment.py` — JD ↔ letter relevance: grounded requirements, core stack and exact role-evidence excerpt.
