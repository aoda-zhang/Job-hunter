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
| Language | the JD's dominant language: `English` / `German` / `Other` / `Unknown` — it decides the letter language |\n| German proficiency requirement | whether the JD explicitly requires fluent German (e.g. “fluent German”, “fließende Deutschkenntnisse”, “verhandlungssicheres Deutsch”); a generic German mention does not count |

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

## 3. Assess fit and identify gaps

Assess the candidate's overall fit against the JD using the CV and known
experience. Identify unsupported must-haves as gaps; do not invent experience.
This assessment is separate from P2: **never select, score, map, rewrite or
tailor P2 based on JD requirements.**

## 4. Select requirements for the company-specific contribution

- Select the 2 most relevant JD requirements in `jd_requirements` to guide the
  company-specific technical contribution in P3.
- Do not map these requirements to Manulife projects, PawHaven, or any P2
  sentence. P2 is fixed and excluded from JD-alignment evaluation.
- Keep all other JD analysis in the analysis notes, not in the letter.

## 5. Output of this step

- A complete JD capture (notes/table; no quota).
- `language` — `en` for an English JD, `de` for a German JD; `Other`/`Unknown` falls back to `en`.
- `jd_language` — the report row value the choice came from.
- `jd_requires_fluent_german` — boolean; `true` only when the JD explicitly requires fluent German or an equivalent level, otherwise `false`. This controls the optional A2 sentence in P4 and does not change any other P4 content.\n- `jd_requirements` — the 2 selected requirements that guide P3, written as
  short noun phrases **in the letter language**. They are not mapped to P2.
- `jd.txt` — the full posting, saved next to the letter. The alignment gate needs
  it for P1/P3 relevance checks; without it the letter fails. If the posting
  cannot be fetched, reuse another city's JD only when the company and role are
  confirmed identical, otherwise set `jd_unverified` and stop.
- `gap` — unsupported requirements, for the review only.
- `company_model` — the JD phrase for how the company works.
- `value_offer` — what you bring to that model (e.g. end-to-end ownership).
- `contribution` — the technical value you bring, without repeating the proof numbers.

Every field that ends up in the letter is written in the JD's language. The CV is
not translated, and the letter is never machine-translated from an English draft:
write the German values directly. A German JD therefore produces German
`company_model`, `value_offer`, `contribution` and `jd_requirements`; the fixed
German skeleton and P2 come from `render.py`.

Select requirements that genuinely matter to the company's technical
contribution, not requirements that happen to match a fixed P2 sentence. If a
must-have has no support in the candidate's experience, mark it as a gap rather
than putting unsupported claims into P3. A different discipline (Java backend,
Python data, ML research) cannot be bridged by wording.
