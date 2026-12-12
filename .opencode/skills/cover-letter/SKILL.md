---
name: cover-letter
description: Create and validate a vacancy-specific, four-paragraph cover letter and PDF in the job description's language.
---

# Cover Letter

Use this Skill to create or revise a cover letter or its PDF. Load only the reference needed for the current step.

## Workflow

1. **Analyse the JD** — read `references/jd-analysis.md` first. Read the complete posting, capture and rank its requirements, determine its language, and classify the role's primary development responsibility. Save the full posting as `jd.txt`. Do not draft before this step.
2. **Research and draft P3** — read `references/p3-guidance.md`. Use the official company website and the JD only; stop when they provide enough verified context.
3. **Prepare the letter data** — read `references/fields.md` for the JSON schema and `references/structure.md` for the four-paragraph formulas, fixed wording and transitions. P2 is supplied by the renderer, never generated per vacancy.
4. **Render**:
   ```bash
   python3 .opencode/skills/cover-letter/scripts/render.py <cover-letter.json>
   ```
5. **Preview when needed**:
   ```bash
   python3 .opencode/skills/cover-letter/scripts/preview.py <run-folder> --list
   python3 .opencode/skills/cover-letter/scripts/preview.py <letter.json>
   ```
6. **Review** — read `references/review.md`, run `scripts/check_letter.py`, and inspect the rendered PDF against the JD. Fix the JSON and rerender; never edit the PDF directly.

## Ownership

| Concern | Owner |
|---|---|
| Complete JD capture, language and requirement classification | `references/jd-analysis.md` |
| P1–P4 formulas, word budgets and transitions | `references/structure.md` |
| Company research and P3 writing | `references/p3-guidance.md` |
| JSON fields and vacancy data | `references/fields.md` |
| Final manual review | `references/review.md` |
| Fixed text, layout and page/word enforcement | `scripts/render.py` |
| Language, grammar and JD-alignment checks | `scripts/check_letter.py`, `scripts/grammar.py`, `scripts/alignment.py` |

Read references at the relevant step only. Do not copy their detailed rules into this Skill.
