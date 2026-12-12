# Run log and application log

Local memory layer. Two files only:

| File | Purpose |
|---|---|
| `reports/runs/YYYY-MM-DD.jsonl` | Run audit, one line per run |
| `reports/applications/YYYY-MM-DD.md` | Application log for that date; the only application record |

`reports/job-index.json` is **legacy**: never read it, never write it, never use it for dedupe or application state. It may remain on disk as history only.

Both active files are Git-ignored and local only: never publish them to `common.reportRepo`.

## 1. Deduplication ownership

Deduplication is performed during Discovery, before this file is written. The authoritative rules are in `job-discovery/references/step-1-collect.md` (run skip sets) and `job-discovery/references/step-2-merge-filter.md` (merge, cross-source handling and shallow filtering). Do not duplicate or redefine those rules here.

## 2. Record applications

Triggers: the user says they applied, names the jobs, or `job-apply` confirms a submit.

1. Find the job in the current run's report, then earlier run reports, then today's application log by URL or company + title.
2. Append one row to `reports/applications/YYYY-MM-DD.md` (create it when missing, merge, never delete rows):

```markdown
# Applications — YYYY-MM-DD

| # | Company | Title | ATS | Status | Applied at | Link | Notes |
|---|---|---|---|---|---|---|---|
| 1 | Example GmbH | Senior Frontend Engineer | Greenhouse | Submitted | 21:48 | [Open](applyUrl) | confirmation page shown |
```

Status values: `Inspected`, `Submitted`, `Blocked`, `Failed`, `Skipped`. Never write a candidate value or a guessed answer.

3. If the job is in the current run's report, append `[applied MM-DD HH:MM]` to its Notes.
4. If ambiguous, ask one question. Never guess or mark a batch.
5. Do not change report counts or decisions.

## 3. Audit schema

Path: `reports/runs/YYYY-MM-DD.jsonl`. Append one line per run; never overwrite.

```json
{
  "runAt": "2026-11-20T21:01:00+08:00",
  "finishedAt": "2026-11-20T21:51:23+08:00",
  "durationSeconds": "<N>",
  "reportPath": "reports/daily/2026-11-20/2026-11-20-2101/report.md",
  "phase": "discovery",
  "scope": { "countries": ["Germany"], "locations": [] },
  "sources": ["LinkedIn"],
  "queryVerbatim": true,
  "uiFiltersVerified": true,
  "queriesBySource": {
    "LinkedIn": ["<search title>", "…"]
  },
  "jobAudit": {
    "cardsCollected": "<N>",
    "mergedUnique": "<N>",
    "shallowFiltered": "<N>",
    "sentToJdReview": "<N>"
  },
  "uiFilters": {
    "LinkedIn": { "datePosted": "Past 24 hours", "employmentTypes": ["Full-time"], "workModes": [], "seniority": null }
  },
  "resultsBySource": { "LinkedIn": "<N>" },
  "resultCount": "<N>",
  "resultPagesOpened": "<N>",
  "resultPagesBySource": { "LinkedIn": "<N>" },
  "searchedBySource": { "LinkedIn": "completed", "Indeed": "skipped (not scheduled today)" },
  "cardsSkipped": "<N>",
  "postingsInspected": "<N>",
  "applyFormsInspected": "<N>",
  "applyBlocked": "<N>",
  "expired": "<N>",
  "appliedSkipped": "<N>",
  "appliedElsewhereSkipped": "<N>",
  "previouslyReportedSkipped": "<N>",
  "matched": "<N>",
  "matchedBySource": { "LinkedIn": "<N>" },
  "thirdPartyMatched": "<N>",
  "review": "<N>",
  "excluded": "<N>",
  "crossSourceDuplicates": "<N>",
  "crossDayRepeats": "<N>",
  "possibleDuplicates": "<N>",
  "stopReason": "<short phrase>",
  "limitations": []
}
```

**This block is a schema, not a record.** Every `<N>` is a placeholder for this run's real value.

Rules:

- `phase` = `discovery` or `apply`. A split run appends one line per phase: the discovery line stops at the report/audit, the apply line carries the final `finishedAt` and `durationSeconds`. The trace audit writes its own summary to `reports/runs/audit-YYYY-MM-DD.jsonl`; never mix it into this file.
- `runAt` = search start; `finishedAt` = report and audit finished; `durationSeconds` = integer difference.
- Use local time with UTC offset. Write `null` when unknown; never estimate.
- **Never write `finishedAt` or `durationSeconds` before the run has actually finished.**
- `reportPath` = this run's report file, exactly as written and published.
- `sources` = platforms attempted in this run, in order. A platform whose schedule is not due today is **not** attempted: leave it out of `sources` and write `searchedBySource.<name>` = `skipped (not scheduled today)`.
- `queriesBySource` = the search titles actually submitted, per source, in order.
- `queryVerbatim` = `true` only when each submitted title was read back and matched its configured string.
- `uiFiltersVerified` = `true` only when every configured filter was confirmed active before reading results.
- `jobAudit` = the step-1 funnel from the report.
- `resultsBySource` / `resultCount` = the count the platform displayed; `null` when absent.
- `matched` / `review` / `excluded` are this run's counts. Never write a day total.
- `appliedSkipped` = jobs in today's log for the same platform; `appliedElsewhereSkipped` = cards skipped because another platform already had the application; `previouslyReportedSkipped` = cards found in the previous run's `job-audit.md` merged list (fallback: its report tables).
- `thirdPartyMatched` is a subset of `matched`.
- `limitations`: only actual limitations; empty on a normal run.

## 4. Retention

Never delete audit lines automatically. Export, clean or rebuild only when the user asks and confirms the scope.
