---
name: cover-letter
description: Generate and validate a vacancy-specific four-paragraph cover letter in the JD's language, using fixed template wording and company-specific P3 content.
---

# Cover Letter

Use this Skill when the user requests a cover letter/PDF or Discovery identifies a matched vacancy that needs one.

This file is the workflow index. Detailed rules belong to the relevant Reference; read only what the current step needs.

## Workflow

1. **Analyse the JD** → `references/jd-analysis.md`. Capture the full posting, rank requirements, record the JD language and classify the P1 development responsibility. Do not draft before this step.
2. **Research the company and prepare P3** → `references/p3-guidance.md`. Use the lightweight official-site + JD process; stop when there is enough verified context.
3. **Build the JSON** → `references/fields.md`. Create one vacancy-specific `cover-letter.json` beside the saved `jd.txt`.
4. **Follow the letter structure** → `references/structure.md`. It owns the four-paragraph formulas, fixed wording, transitions and word budgets.
5. **Render**:
   ```bash
   python3 .opencode/skills/cover-letter/scripts/render.py <cover-letter.json>
   ```
6. **Review** → `references/review.md`. Run the single-letter checks and, for a batch, `check_batch.py`; manually inspect the PDF against the JD. Fix the JSON, not the PDF.

When Discovery identifies a `Message to the Hiring Team` textarea, also create `<letter dir>/message.md` with a shortened 3–5 sentence version of this vacancy's letter in the JD's language. The Apply Skill uses this file for that text field. Do not create it when no message field is present.

## Reference ownership

| Reference | Owns |
|---|---|
| `jd-analysis.md` | Full JD capture, requirement ranking, fit/gap separation and P1 responsibility classification |
| `p3-guidance.md` | Company research and P3 writing rules |
| `fields.md` | JSON schema, personal facts, approved-letter and vacancy-file rules |
| `structure.md` | Fixed/dynamic paragraphs, wording, transitions and word budgets |
| `review.md` | Automated checks and final manual review |

## Boundaries

- Do not copy the detailed rules from References into this Skill.
- The renderer and checkers are authoritative for deterministic formatting and validation; do not override their results manually.
- The Apply Skill owns form filling, PDF upload and submission. This Skill prepares and validates the vacancy-specific letter only.

## Scripts

- `scripts/render.py` — render the one-page DIN 5008 PDF.
- `scripts/preview.py` — inspect template cases without changing the saved PDF.
- `scripts/check_letter.py` and `scripts/check_batch.py` — single-letter and batch validation.
- `scripts/ensure_pdf.py` — apply-time freshness check used by the Apply Skill.
- `scripts/alignment.py` and `scripts/grammar.py` — deterministic JD-alignment and language checks; update only when implementation changes are explicitly requested.
