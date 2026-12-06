---
name: cover-letter
description: Fill the fixed four-paragraph cover-letter template from a small JSON file, in the JD's language (English or German), using a JD analysis and evidence bank. Personal facts stay fixed; only company/JD fields change.
---

# Cover Letter

Use this skill whenever the user asks for a cover letter or a cover-letter PDF.

**Language follows the JD.** A German JD gets a German letter, an English JD an
English letter. The CV is never translated. `common.preferredReportLanguage` is
the report language only and never decides the letter language. A JD recorded as
`Other` or `Unknown` falls back to English and the reason is recorded.

One page, four paragraphs. German: 250–300 words recommended, 220–350 allowed. English: 200–280 words recommended, 200–300 allowed. The page geometry is the hard limit: the renderer refuses a letter whose closing and signature would cross the DIN 5008 bottom margin.

This file is the index. Read only the reference the current step needs.

## Workflow

1. **Read the JD** → `references/jd-analysis.md`
   Capture the complete JD (responsibilities, must-have/nice-to-have technical,
   non-technical, domain, conditions, gaps), then rank it. Do not draft before
   this; only the one-page letter is limited to 3 selected requirements.
   Record the JD's dominant language as `English` / `German` / `Other` /
   `Unknown` and copy it from the report row. Save the posting text to
   `<letter dir>/jd.txt` — the alignment gate compares the letter against it.
2. **Choose the requirement angle** → `references/requirement-angles.md`
   Pick one primary angle and a fixed evidence combination. This is the file the
   user reviews before a new letter is written.
3. **Pick the evidence** → `references/evidence-bank.md`
   2 Manulife ids. P2 always ends with the fixed PawHaven sentence (with the
   GitHub link); the dynamic PawHaven proof is retired. Never Newegg/Hucai.
4. **Fill the JSON** → `references/fields.md`
   `language`, `jd_language`, `company`, `company_short`, `role`,
   `company_city`, `core_tech`, `source`, `company_model`, `value_offer`,
   `contribution`, `evidence_ids`, `proof_points`, `jd_requirements`,
   `requirement_map`, `salutation`. Every free-text value is written in `language`: for `de` the
   proof points, `company_model`, `value_offer` and `contribution` are German,
   not English translated by the renderer.
5. **Render** → `references/structure.md` for paragraph formulas and transitions
   ```bash
   python3 .opencode/skills/cover-letter/scripts/render.py <cover-letter.json>
   ```
6. **Review** → `references/review.md`
   Run `scripts/check_letter.py`, then read the PDF against the JD. Fix the JSON,
   not the PDF.

## Fixed and dynamic

| Part | Fixed / dynamic |
|---|---|
| Header, date, signature, closing | fixed per language |
| Company, short name, role, city | dynamic |
| P1 — who + why company/role | dynamic (`company_model` + `value_offer`) |
| P2 — proof | dynamic (`proof_points`, 2 Manulife) + fixed PawHaven sentence |
| P3 — technical value | dynamic (`contribution`) |
| P4 — German, visa, relocation, notice, contact | fixed per language |

The fixed sentences exist once per language in `scripts/render.py` (`P1`, `P2_LEAD`,
`P4`, `SUBJECT`, `CLOSING`). A German letter must contain no English fixed
sentence and an English letter no German one; the checker enforces this.

## Hard rules

- **JD alignment is a checked step, not a claim.** `requirement_map` links each
  of the 2 `jd_requirements` to one Manulife proof point and its evidence id. The
  gate (`scripts/alignment.py`) verifies: the requirement is grounded in `jd.txt`
  (≥70% of its content words) and its `jd_quote` is verbatim; the mapped
  evidence clause actually shows the requirement; the mapping is one-to-one and
  uses 2 Manulife ids; `core_tech` appears in the JD; `company_model` is
  grounded in the JD; `contribution` reuses requirement vocabulary. A missing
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
- **Evidence: exactly 2 Manulife ids.** The technical proof is always **M1** (`designed and developed reusable investment transaction modules across frontend and backend for a platform serving 3.6M investors and 5,000+ advisers across 5 markets`). The AI proof is **M5**. **M2 (frontend account migration) is retired** and must not be used. P2 ends with the fixed PawHaven sentence (with the clickable PawHaven link); the dynamic PawHaven proof is retired. Never 3 Manulife, no Newegg/Hucai.
- **P2 structure.** German: proof 1 continues the lead as `verb + ich`
  (`entwickelte ich …`); proof 2 is a full sentence starting with a capital.
  English: proof 1 starts with `I`, proof 2 starts with a capital. The fixed
  PawHaven sentence follows. The checker fails a missing subject or a lowercase
  later proof.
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
- **P3 is company-specific, not a generic value statement.** `contribution` must name the company (`company_short`) and use at least two JD-specific business/domain terms (for example `Multibanking`, `Instandhaltungssoftware`, `Shopify-Themes`, `subcontractor management`). A P3 that still works after swapping the company name fails `check_letter.py`.
- **No invented facts.** No PostgreSQL, Java, Python, ML research, formal
  mentoring or consulting claims the CV does not support.
- **P1 opens with the first name only**: `My name is Qi.` / `Ich bin Qi, …`, and
  contains `I am confident…` / `Ich bin überzeugt…`.
- **Never guess gender.** English: `Dear Simon Meyer,` (full JD name, no title).
  German: `Guten Tag Simon Meyer,` (full JD name, never `Herr`/`Frau`/`Dr.`),
  or `Sehr geehrte Damen und Herren,` when the JD names nobody.
- **German letter shell**: subject `Bewerbung als {role}`, closing
  `Mit freundlichen Grüßen`, date `6. Dezember 2026`, no English leftovers.
- **No repetition.** P2 is proof with results; P3 is technical value for the company.
  The same stack list must not appear in P1, P2 and P3.
- **Transitions are required**: P1→P2 the fixed `During the past five years,` /
  `In den vergangenen fünf Jahren`, P2→P3 the technical-value sentence,
  P3→P4 the fixed practical paragraph.
- **No encyclopedia sentences** (`X is a European consulting company`).
- Personal facts live in the Git-ignored `cover-letter-personal.json`; never
  rewrite them per application. Company content comes from `company_model` and
  `value_offer` in the job JSON, not from a per-company override.
- One vacancy = one PDF: `Qi_Zhang_Cover_Letter.pdf` next to the JSON, unless the
  JD dictates a filename.

## References

| File | Purpose |
|---|---|
| `references/structure.md` | four-paragraph formulas in both languages, word budgets, transitions |
| `references/jd-analysis.md` | how to extract and rank JD requirements, language capture |
| `references/requirement-angles.md` | angle → evidence combination → bullet direction (review surface) |
| `references/evidence-bank.md` | M1–M5 with outcomes and cautions; P1–P3 retired in P2, fixed PawHaven sentence used |
| `references/fields.md` | JSON fields, example, fixed/dynamic |
| `references/review.md` | mechanical + qualitative JD alignment review |

## Scripts

- `scripts/render.py` — DIN 5008 layout, per-language templates, proof points,
  one-page and word-limit enforcement.
- `scripts/check_letter.py` — language/JD-language match, required fields, evidence
  ids, word count, grammar gate, banned phrases, language purity, previous
  employers, repeated phrases, rendered evidence.
- `scripts/grammar.py` — LanguageTool (de-DE / en-US) plus high-precision rules
  for the letter's own language: German collocations, separable verbs, anglicisms
  and English leaks; English agreement slips, clichés and jargon.
- `scripts/alignment.py` — JD ↔ letter relevance: grounded requirements, verbatim
  JD quotes, requirement ↔ evidence mapping, core stack and `company_model`
  grounding.
