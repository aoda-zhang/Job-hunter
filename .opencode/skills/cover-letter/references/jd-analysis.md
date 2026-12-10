# JD analysis before writing

Read the **whole JD** first. There is no limit on what you extract; the limit
only applies to what the one-page letter can carry.

## 1. Capture the complete JD

Do not reduce the JD to three bullets while reading. Capture every relevant
statement, in the JD's own structure:

| Area | What to capture |
|---|---|
| Role mission | why the role exists, what it owns, who it serves |
| Responsibilities | every task, project type, delivery stage, client interaction |
| Must-have technical | required languages, frameworks, architectures, tools, data, cloud |
| Nice-to-have technical | “experience with”, “a plus”, “advantageous” |
| Non-technical | analysis/requirements, architecture, quality, ownership, consulting, mentoring, communication |
| Domain / context | product, market, client model, team shape, scale, regulatory context |
| Conditions | seniority, language level, location/remote, visa, salary if stated |
| Hidden signals | repeated words, what the team stresses, what the role is really judged on |
| Language | the JD's dominant language: `English` / `German` / `Other` / `Unknown` — it decides the letter language |

Keep this as notes or a table. A 15-item list is fine; the letter will not use
all of it.

## 2. Rank every requirement

| Priority | Meaning | Used in the letter |
|---|---|---|
| Must | in responsibilities and requirements, repeated or central | P1/P3 context |
| Important | tied to the team or product, but secondary | P3 if it informs a concrete contribution |
| Nice | “a plus”, one mention, no CV evidence | omit |
| Gap | required, but the CV has no evidence | state to the user, never fake |

The goal is **complete understanding**, then deliberate selection — not a quota.

## 3. Keep fit/gap assessment separate from P3 drafting

Assess the candidate's fit against the JD's must-have requirements as a separate
review step, using the CV and established candidate information. Record
requirements without supporting evidence in `gap` and report those gaps to the
user; do not imply that an unsupported requirement is met.

This fit/gap assessment must not feed P3. P3 uses only the fixed capability
anchor definitions derived from the immutable P2; it does not consult the CV or
restate candidate projects, achievements or skills. P2 remains fixed and is
never selected, scored, rewritten or tailored based on JD requirements.

## 4. Select JD context for P3

- Select 2 relevant JD requirements in `jd_requirements` as role-context
  anchors for P3. Prefer business/domain responsibilities or the role's
  purpose; do not turn them into a list of technologies.
- P3 is written using the immutable Foundation, one or two P2-derived
  capability anchors, official company research and the role context in the JD.
  Do not consult the CV or repeat Manulife, PawHaven, GitHub Copilot or any P2
  proof point in the paragraph. P2 remains fixed and excluded from JD scoring.
- For the company research and P3 structure, follow `p3-guidance.md`.
- Keep the separate CV-to-JD fit/gap assessment in the review notes and report
  unsupported must-have requirements to the user. Never transfer those gaps
  or candidate evidence into P3.
- Keep all other JD analysis in the analysis notes, not in the letter.

## 5. Output of this step

- A complete JD capture (notes/table; no quota).
- `language` — `en` for an English JD, `de` for a German JD; `Other`/`Unknown` falls back to `en`.
- `jd_language` — the report row value the choice came from.
- `jd_requires_fluent_german` — `true` only if fluent German is explicitly required; otherwise `false`.
- `jd_requirements` — the 2 selected requirements that guide P3, written as
  short noun phrases **in the letter language**. They are not mapped to P2.
- `jd.txt` — the full posting, saved next to the letter. The alignment gate needs
  it for P3 contribution checks; without it the letter fails. If the posting
  cannot be fetched, reuse another city's JD only when the company and role are
  confirmed identical, otherwise set `jd_unverified` and stop.
- `gap` — unsupported requirements, for the review only.
- `p3_version` — exactly `hybrid_v1`.
- `p3_review` — selected one or two anchor IDs (`A`, `B`, `C`), selection rationale,
  verified company evidence, official company source URL and JD role evidence.
- `contribution` — exact fixed Foundation sentence followed by two dynamic
  sentences: company-specific interest and potential contribution. See
  `p3-guidance.md`; do not include P2 proof points or technology lists.

Every field that ends up in the letter is written in the JD's language. The CV is
not translated, and the letter is never machine-translated from an English draft:
write the German values directly. A German JD therefore produces German
`contribution`, `jd_requirements` and internal `p3_review` text; the fixed
German skeleton and P2 come from `render.py`.

Select JD requirements that genuinely describe the role and company context.
Separately select one or two capability anchors by matching their fixed P2
meaning to verified company context and JD responsibilities; record the rationale
in `p3_review`. Do not use candidate-CV fit or technology keyword matching to
select anchors. Company facts must be verified from the official source; do not
infer unreported company problems or claim personal experience.
