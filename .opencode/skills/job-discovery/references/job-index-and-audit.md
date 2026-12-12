# Job index and audit

Local-only memory references for Discovery and Apply. The active files are:

- `reports/runs/YYYY-MM-DD.jsonl` — append-only Discovery/Apply run audit.
- `reports/applications/YYYY-MM-DD.md` — append-only application history.

Both are Git-ignored. Never publish either file. `reports/job-index.json` is legacy: never read, write, migrate or recreate it.

## Load only the needed reference

- Before the first Discovery platform, read `dedupe.md` for previous-run/applied sets and dedupe rules.
- When recording an application, read `application-log.md` for the log schema and status rules.
- When appending or validating a run audit, read `run-audit.md` for its JSONL schema and retention rules.

Do not load all three references when only one is needed.
