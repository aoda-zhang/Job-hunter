# Discovery dedupe

## 1. Dedup

The skip sources are exactly two:

1. **Previous-run set** — every job ID / canonical URL in the merged list of the single most recent earlier **job-search** run's `<run>/job-audit.md`, **whatever its status** (`sent to JD review`, `matched`, `needs review`, `excluded`, `removed by shallow filter`, `previously reported`, `already applied (skipped)`). A vacancy the previous run merged, opened, excluded, left in review or shallow-filtered is examined once and never re-opened by the next run. Fallback only when that `job-audit.md` is missing or has no merged list: use the previous job-search `report.md` tables and record the fallback in `limitations`. A card in this set is not opened, not judged and not listed; count it as `previously reported`.
2. **Today's applications** — every row in `reports/applications/YYYY-MM-DD.md`, mapped to normalized `company + title + city`. Those vacancies are `already applied (skipped)` on any platform.

Everything else is checked. No older run's audit is read (`common.dedupe.previousRunOnly`) and no older application log is read (`common.dedupe.checkAppliedHistory: false`).

- Override only on explicit user request (named jobs, a company, a status); exempt those keys for that run and record the exemption in `limitations`.
- The first run of a day with no earlier report and no application log checks everything.
- Add a row to today's log the moment an application is submitted, so a later pass the same day sees it.

Soft dedup: compare `normalized company + normalized title + city`, without the platform name.

- Normalize: lowercase; strip punctuation, extra spaces, `(m/w/d)`, `(f/m/d)`, `(all genders)`, and GmbH, AG, SE, Inc, Ltd, LLC, GmbH & Co. KG.
- Keep level words (Senior, Junior, Lead). City remains part of the soft-dedup key; never normalize two different cities as the same location.
- **One location per company + role:** after deduplication, treat the same company + title posted in several cities as one application. Keep the most popular city — Munich, else Berlin, else Hamburg, Frankfurt, Cologne, Stuttgart, Düsseldorf, else the first — and record the other cities as `duplicate location` in `job-audit.md`. Do not list, open or apply to those duplicate locations.
- Different ID hit: write `⚠️ possible duplicate`; add `⚠️ possibly applied MM-DD` when the other posting was applied to.
- Annotate only; never delete, reclassify or merge counts.

Cross-source dedup (`common.dedupe.crossSource` / `.skipApplied`, default `true`):

- Before opening a card on a platform, look up its normalized key in today's application log. When that entry belongs to another platform, skip the card and count it as **applied on another platform (skipped)**. It never becomes a match, review or excluded row, and `job-apply` must never file it again.
- With `crossSource: true`, the same normalized `company + title + city` on two platforms is one vacancy: keep the first source's row and annotate the later source's row `⚠️ same job on <source>`. Keep the audit rows separate; do not merge their evidence or change a decision.
- With `skipApplied: false`, cross-source duplicates are still annotated but not skipped.
- With `crossSource: false`, do not apply company/title/city cross-source dedupe; only canonical URL / job ID dedupe applies across platforms.
