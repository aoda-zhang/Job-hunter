# Cover letter review

Use this file only for the final review step. Detailed writing rules live in `structure.md` and `p3-guidance.md`; JD analysis and JSON field rules live in `jd-analysis.md` and `fields.md`. Automated checks belong to the Python scripts.

## 1. Run automated checks

For one letter:

```bash
python3 .opencode/skills/cover-letter/scripts/check_letter.py <cover-letter.json>
```

For a batch:

```bash
python3 .opencode/skills/cover-letter/scripts/check_batch.py <run-folder>
```

Do not manually duplicate or override script checks. If a check fails, fix the
source JSON, render the PDF again, and rerun the checks. Do not edit the PDF
directly.

## 2. Manual review

The scripts cannot establish whether company research is accurate or whether
the finished letter reads naturally. Review only these points:

- **P3 accuracy and specificity:** verify its company/product detail against
  the official company website and the JD; confirm that the stated interest
  and potential contribution are genuinely relevant to that company. Follow
  `p3-guidance.md`.
- **No unsupported claims:** confirm that the letter does not invent company
  facts, candidate experience or capabilities.
- **Whole-letter flow:** read P1–P4 together. The progression should feel
  natural: professional positioning → fixed evidence → company-specific
  interest and contribution → practical details.
- **PDF presentation:** inspect the rendered PDF for readable spacing,
  alignment, clipping and a professional one-page layout.

Finish only when the automated checks pass and these manual points are sound.
