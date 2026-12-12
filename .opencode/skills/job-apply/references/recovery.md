# Application recovery and trace audit

Load only when a third-party bot-check retry or an independent trace audit is triggered. Do not load during ordinary form completion.

## 4d. Third-party bot-check retry queue

A Cloudflare-style verification page, `verify you are human`, `unusual activity` or an `automated access` warning on an **employer/ATS** host is deferred, not abandoned:

1. **Defer.** Close only that third-party tab. Record `blocked (pending retry): <exact on-screen text>` in the vacancy's `fields.json` and today's applications log (status `Blocked`, note `pending retry 0/2`). Never add it to `help.json`. Keep the original `applyUrl` so the retry uses the same direct entry. Continue with the next vacancy.
2. **Retry before moving to the next language group.** After all initial English applications have a recorded outcome, retry every deferred English bot-check vacancy (up to 2 retries each) before starting any German application. After all initial German applications, retry deferred German vacancies before starting Other/Unknown. Retry Other/Unknown after their initial attempts. Within each group, preserve report order and handle one job at a time. Attempt **normal recovery only**: reopen the recorded `applyUrl` (prefer the employer's direct apply URL over the redirect chain), reload once, and let an automatic interstitial finish. Never solve or answer a CAPTCHA puzzle yourself — hand it to the user with `browse.handoff` — and never use stealth or proxies to defeat the check. Signing in and creating the portal account are allowed and expected.
3. **Up to 2 retries per vacancy.** A retry that clears the check is completed normally: fill, run the verification checklist in `verification.md`, submit per `applications.externalApply`, and move the row to the Submitted section like any other application.
4. **After 2 failed retries,** stop retrying that vacancy, keep the tab closed, set the final `fields.json` note to `blocked: <exact signal> (2 retries failed)` and write the final Notes marker in `common.preferredReportLanguage` naming the bot check and the retry count — e.g. Chinese `未自动提交：Cloudflare 校验（重试 2 次仍失败）`. Record the final status in the applications log.
5. This queue never applies to a primary-platform signal: that stops the whole run under the Apply Skill's hard rules with no retry. Retry only bot checks and transient sign-in failures; a missing document or an unconfigured answer stays a hard blocker.

## 4g. Independent trace audit (one retry round)

The report cannot certify itself. After the apply pass, run the trace audit; it reads the browser calls OpenCode recorded for this run and checks every `blocked` row against them.

```bash
.opencode/scripts/audit-run-trace.py <run-folder> --since <apply-phase-start-epoch> --repo <repo>
```

It writes `<run>/audit/trace.json`, `<run>/audit/retry.json` and `<run>/audit/trace.txt`. It never edits `report.md`, the applications log or any `fields.json`; never edit its output either.

- `thin` — the recorded attempt does not support "blocked": no trace for the vacancy, an absence claim without the the apply-control scan in `apply-control-discovery.md`, Apply clicked without reading the landing page, a claimed wall the page text does not show, or ≤2 interactions. `fabricated` — verification says pass but no field was touched.
- When `triggered` is `true`, work `<run>/audit/retry.json` **once**, in order, exactly like a normal application: the apply-control discovery procedure, fill, the mandatory verification checklist in `verification.md`, submit. Do not treat the earlier blocked note as evidence and do not borrow another vacancy's outcome.
- That retry is the only extra round. If the coverage gate still fails afterwards, stop and report the remaining rows as `not_started`; do not start a second audit or a second retry.
- The scheduler runs this itself (`daily-run.sh`, `JOB_HUNTER_MAX_CONTINUATIONS` default `1`). A manual single-session run must run it before finalising the report. The coverage gate remains the hard stop; the audit only decides where the retry goes.
