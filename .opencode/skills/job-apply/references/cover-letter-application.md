# Vacancy-specific cover-letter application

Load only when `common.isNeededCover` is `true` or the current vacancy's application form exposes a cover-letter field. Do not load for vacancies that need no cover letter.

## Prepare the vacancy-specific letter

Generate a letter for every vacancy when `common.isNeededCover` is `true`; also generate one whenever this vacancy's form exposes any cover-letter field, regardless of whether the field is required or optional or whether the legacy `applications.coverLetterMode` setting is enabled.

Use only this vacancy's saved JD. If its `jd.txt` does not exist yet, click any `… more` / `Show more` control first, then copy the complete About the job text into this vacancy's own `<run>/<Company>-<JobTitle>/jd.txt`. Keep `jd_requirements` grounded in that JD. Generate the letter using the `cover-letter` Skill and renderer, then run `check_letter.py` and the JD-alignment check. A failed or unverified letter must not be uploaded; regenerate it from the correct JD or record the vacancy as blocked if the source cannot be verified.

## Fill the cover-letter field

Whenever the application form exposes **any** cover-letter field, fill it. This includes file-upload/attachment fields and text areas such as `Message to the Hiring Team`. Record whether the field is formally required in `coverLetterRequired` and preserve the exact evidence text in `fields.json`; required/optional status is informational only and does not decide whether to provide the letter.

- **Use only the letter belonging to this exact vacancy.** Resolve the current vacancy's own `<run>/<Company>-<JobTitle>/cover-letter.json`, `jd.txt` and rendered PDF. Verify that the JSON metadata and JD text identify the same company, published role and canonical job URL/job ID as the application being filled. The `jd.txt` and JSON must be in this vacancy's folder. Never use a generic/root-level letter, a letter from another company or role, or a letter generated for a different JD — even if the title or company looks similar. Never fall back to another vacancy's PDF.
- **The PDF must not lag its JSON.** Discovery can still patch `cover-letter.json` after `report.md` exists, so the stored PDF may be an older render of the same letter. Before uploading, run `python3 .opencode/skills/cover-letter/scripts/ensure_pdf.py <cover-letter.json>`: it prints `reused <pdf>` and leaves the file untouched when the PDF is at least as new as the JSON, and prints `rerendered <pdf>` when the PDF was missing or stale and it had to render that JSON once. Upload the path it prints and run `check_letter.py` (and the JD-alignment check) before filling the field. Rendering is layout only — it never rewrites the letter's content, never regenerates the letter, never costs a model call, and never creates a second application. Record the printed case as `coverLetterRender: "reused"` or `"rerendered"` in `fields.json`.
- Use the language, JSON and rendered PDF produced by the `cover-letter` Skill. Never override its JD-language or validation results during upload.
- For a file-upload field, upload the PDF rendered from this vacancy's own JSON in this vacancy's folder. Confirm the form's accepted file types; if PDF is not accepted, do not substitute a generic or another vacancy's document — record the concrete blocker. If the form offers a text box / hiring-team message field, read this vacancy's `message.md` created by the `cover-letter` Skill and enter it verbatim. If both upload and text fields are present, complete both.
