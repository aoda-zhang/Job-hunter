# Step 2 — Merge and shallow-filter

Read this file after every source in step 1 is collected. It turns the raw `job-audit` cards into one row per vacancy and decides which rows go to JD review.

## 1. Merge

Apply the canonical URL / job ID, normalized company-title-city, cross-source and possible-duplicate rules in `job-index-and-audit.md` §1. Keep one row per vacancy and retain every search title that returned it. Do not invent a separate deduplication rule here.

## 2. Skip sets

Apply the previous-run, today's-applied and cross-platform-applied sets from `job-index-and-audit.md` §1 before title filtering. Also apply the card-age/lookback gate from `step-1-collect.md`: an out-of-window card is never opened or shown in the report; a card with no printed age proceeds to Step 3.

## 3. No stack pre-filter

Do not remove a row because its title names Java, Spring, Python, C#, .NET, PHP, Go, Ruby, Kotlin or Scala. The stack is judged only from the full JD in step 3, where **any one concrete CV frontend/backend term — React, TypeScript, JavaScript, React Native, Vue, Angular, Redux, HTML, CSS, Node.js, NestJS or Express — makes the role a match**. A title-level stack guess is never a mismatch.

`common.jobTitles.stackExclude` / `stackIncludeOverride` are retired and ignored. Keep every title that passes the shallow title filter (§4) for JD review. A Java backend title whose JD mentions React must reach step 3, not be dropped here.

Examples:

- `Senior Software Engineer (Java/SpringBoot)` → kept for JD review; step 3 decides from the full JD.
- `Full-Stack Developer (Python)` → kept; step 3 decides.
- `JavaScript Developer` → kept.

Why this changed: a title cannot prove the JD has no React/JavaScript/TypeScript content. Reading the full JD is the only reliable gate, and one concrete CV term is enough. Generic REST/microservices/Kubernetes/DevOps/CI/CD terms do not count alone.

## 4. Shallow title filter

This is a **title-only** filter. First check `common.jobTitles.shallowExclude`: when the published title contains any configured string (case-insensitive substring), set the row to `removed by shallow filter` immediately — no JD is opened. **Guard:** after the usual normalization and German-title translation, a title that contains any `common.jobTitles.include` phrase is never dropped by this list; it goes to JD review. The list only removes titles that cannot be a configured role anyway (e.g. pure SAP/consultant/internship titles). Then drop a row when the title is *obviously* outside the family:

- it names a clearly different profession: `UX Designer`, `Product Manager`, `Talent Acquisition`, `Sales Engineer`, `Accountant`;
- it contains a `common.jobTitles.excludeWords` word: `Lead`, `Staff`, `Principal`, `Architect`, `Manager`, `Head of`, `CTO`, `Director`, `VP`;
- it names a clearly different software discipline: `Embedded`, `SAP Functional Consultant`, `DevOps`, `Data Scientist`.

**Never drop** `Software Engineer`, `Developer`, `Engineer`, `Product Engineer`, `Application Engineer`, `Full-Stack`, `Frontend`, `Backend`, `Web`, a German equivalent (`Entwickler`, `Ingenieur`, `Softwareentwickler`, …), or any title containing a configured role noun.

**QA / DevOps titles are never decided here.** A title that names pure testing (`QA`, `Quality Assurance`, `Tester`, `Testmanager`, `Softwaretester`) or pure operations (`DevOps`, `SRE`, `System Administrator`, `Infrastructure Engineer`, `Betriebsingenieur`) is **kept for JD review**, not dropped by the shallow or early-strict title filter. Only the full JD in step 3 can confirm that the role has no software-development duties; until then it stays in the review set.

When in doubt, keep it. `Software Engineer` is not a mismatch — it is an unknown that step 3 decides from the JD. Never remove a row because it "looks unlikely".

### 4.1 Early strict title match (`common.jobTitles.earlyStrictMatch`)

When the flag is `true`, apply the step-3 title gate here instead of opening the JD:

- Normalize and translate the published title exactly as `step-3-jd-review.md` §2.1 describes (gender markers and punctuation stripped, `Softwareentwickler` → `Software Engineer`, `Entwickler` → `Developer`, `Ingenieur` → `Engineer`, …).
- If the normalized title does not contain any `common.jobTitles.include` phrase, or contains a `jobTitles.excludeWords` word, set the row to `removed by early strict title match` and never open it.
- This is a title-only gate: it does not read the JD, does not judge language, keywords, work mode or seniority.
- With the flag `false` the old behaviour applies: ambiguous titles are kept for step 3.

## 5. Update job-audit

- Set `Status` to `removed by shallow filter` for every dropped row; the title itself is the reason.
- Leave every surviving row at `sent to JD review`.
- Update the counts line:

```markdown
This run: 2 search titles · 324 cards · 228 unique · 18 removed by shallow filter · 210 sent to JD review
```

- The merged list keeps its merged order (company, then title); `#` restarts at 1.

## 6. Hand off

Step 3 opens the `sent to JD review` rows in the order they appear in `job-audit`, one at a time. A row that was deduplicated, skipped or shallow-filtered is never opened.
