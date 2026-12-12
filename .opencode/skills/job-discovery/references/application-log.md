# Application log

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
