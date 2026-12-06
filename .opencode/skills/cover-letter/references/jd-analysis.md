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
| Must | in responsibilities and requirements, repeated or central | P1 + P2 |
| Important | tied to the team or product, but secondary | P2 if it fits |
| Nice | “a plus”, one mention, no CV evidence | omit |
| Gap | required, but the CV has no evidence | state to the user, never fake |

The goal is **complete understanding**, then deliberate selection — not a quota.

## 3. Map every must/important requirement to evidence

| JD requirement | Evidence | Result | Gap? |
|---|---|---|---|
| full-stack delivery | M1 + M2 | 5 markets; 1,000+ customers/month | — |
| architecture | M1 + M3 | reuse across markets; 3 days → 1 day | — |
| engineering quality | M4 | regression 4 days → 2 days | — |
| AI-assisted workflows | M5 | adopted by 3 teams | — |
| 0→1 ownership | P1 + P2 | 7 modules, 3 services, CI/CD | — |
| PostgreSQL | — | — | gap: CV shows MongoDB |

## 4. Select for the one-page letter

- The letter carries **2 requirements** in `jd_requirements`.
- Those 2 must be the highest-priority requirements that the CV can actually
  support.
- The 2 evidence ids are Manulife ids, each mapped to one of those requirements.
  P2 then ends with the fixed PawHaven sentence (with GitHub link), which is not
  mapped to a requirement.
- Everything else stays in the analysis, not in the letter.

## 5. Output of this step

- A complete JD capture (notes/table; no quota).
- `language` — `en` for an English JD, `de` for a German JD; `Other`/`Unknown` falls back to `en`.
- `jd_language` — the report row value the choice came from.
- `jd_requirements` — the 3 selected requirements, written as short noun phrases **in the letter language**.
- `requirement_map` — one entry per requirement: `requirement`, `evidence_id`,
  `proof_index`, `jd_quote`. The quote is copied verbatim from the JD and proves
  the requirement is real; the evidence id must be the CV fact that shows it.
- `jd.txt` — the full posting, saved next to the letter. The alignment gate needs
  it; without it the letter fails. If the posting cannot be fetched, reuse another
  city's JD only when the company and role are confirmed identical, otherwise set
  `jd_unverified` and stop.
- `evidence_ids` — exactly 2 Manulife ids.
- `proof_points` — 2 rewritten Manulife sentences, one per requirement, with
  results, **in the letter language**; the fixed PawHaven sentence is appended by
  the renderer.
- `gap` — unsupported requirements, for the review only.
- `company_model` — the JD phrase for how the company works.
- `value_offer` — what you bring to that model (e.g. end-to-end ownership).
- `contribution` — the technical value you bring, without repeating the proof numbers.

Every field that ends up in the letter is written in the JD's language. The CV is
not translated, and the letter is never machine-translated from an English draft:
write the German values directly. A German JD therefore produces German
`proof_points`, `company_model`, `value_offer`, `contribution` and
`jd_requirements`; the fixed German skeleton comes from `render.py`.

The requirement is only usable when the CV evidence shows it. Before selecting a
requirement, check that `EVIDENCE_BY_LANG[language][evidence_id]` contains its key
terms — `alignment.py` does exactly that and fails when a requirement is mapped to
evidence that does not mention it. If a must-have has no CV evidence, do not put
it in `jd_requirements`. Either
mark it as a gap or choose the next strongest requirement. A different discipline
(Java backend, Python data, ML research) cannot be bridged by wording.
