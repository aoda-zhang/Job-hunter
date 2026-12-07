# Step 2 — Merge and shallow-filter

Read this file after every source in step 1 is collected. It turns the raw `job-audit` cards into one row per vacancy and decides which rows go to JD review.

## 1. Merge

1. Deduplicate by canonical URL / job ID first.
2. Then deduplicate by normalized `company + title + city` across this pass's titles.
3. One vacancy = one row. Keep every search title that returned it in `Search titles`.
4. Cross-source duplicates are annotated per the cross-source rules in `SKILL.md` §2 — never merged, never decided differently.
5. A same-platform duplicate with a different job ID (multi-city, repost, bilingual) is flagged `⚠️ possible duplicate`; add `possibly applied MM-DD` when the earlier twin was applied to. Use the known set from `SKILL.md` §2 plus this run's rows.

## 2. Skip sets

Apply, before the title filter:

- the previous-run set → status `previously reported` (built from the previous job-search run's `job-audit.md` merged list, every status; a feed-only run has no audit and is never this set; see `job-index-and-audit.md` §1);
- entries in today's `reports/applications/YYYY-MM-DD.md` → status `already applied (skipped)`;
- the applied set from another platform → status `applied on another platform (skipped)`.

Also drop, before the title filter, every card whose recorded card age is outside `common.lookbackHours` (or `platforms.<name>.search.lookbackHours`) → status `dropped: outside lookback`. This is a pre-open drop: never open the JD, never carry the row into matched, review or excluded, and never show it in `report.md`. A card with no printed age stays in the review set and step 3 decides.

None of these are opened in step 3 and none appear in the matched, review or excluded tables.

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
