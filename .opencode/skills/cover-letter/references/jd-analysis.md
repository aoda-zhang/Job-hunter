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
| full-stack delivery / Node.js backend | M1 | 5 markets, 3.6M investors | — |
| frontend ownership / migration | M2 | 1,000+ customers/month | — |
| AI-assisted workflows | M5 | adopted by 3 teams | — |
| PostgreSQL | — | — | gap: CV shows MongoDB |

## 4. Select for the one-page letter

- Pick the **angle** first: `fullstack`, `frontend` or `ai`.
- Select the **two strongest evidence-backed requirements** for the letter.
  Both map to the angle's Manulife evidence (`fullstack → M1`,
  `frontend → M2`, `ai → M1 and M5`).
- P1 is written from the strongest match between the candidate's real experience
  and the role's highest-priority requirement. It is not a generic profile
  summary. Mention 9+ years only when the role's seniority or explicit
  experience requirement makes that fact useful; describe it as overall
  software-engineering experience, not as years in a specific stack/domain.
- P1 also includes the short source sentence:
  `I came across the {role} opening at {company_short} on {source}.`
  Keep the source sentence concise; adapt the preposition for referrals.
- P2 is fixed by the angle and always ends with the fixed PawHaven paragraph.
  PawHaven is deliberately retained in every letter: it demonstrates independent
  end-to-end frontend/backend delivery and personal motivation. It is not mapped
  to a JD requirement.
- P3 combines a company-specific reason for interest with a credible explanation
  of how the candidate's engineering experience can help that company.
- Everything else stays in the analysis, not in the letter.

## 5. Output of this step

- A complete JD capture (notes/table; no quota).
- `language` — `en` for an English JD, `de` for a German JD; `Other`/`Unknown` falls back to `en`.
- `jd_language` — the report row value the choice came from.
- `jd_requirements` — exactly 2 selected requirements, written as short noun phrases **in the letter language**.
- `requirement_map` — one entry per requirement: `requirement`, `evidence_id`,
  `proof_index`, `jd_quote`. The quote is copied verbatim from the JD and proves
  the requirement is real; the evidence id must be the CV fact that shows it.
- `jd.txt` — the full posting, saved next to the letter. The alignment gate needs
  it; without it the letter fails. If the posting cannot be fetched, reuse another
  city's JD only when the company and role are confirmed identical, otherwise set
  `jd_unverified` and stop.
- `angle` — `fullstack`, `frontend` or `ai`; P2 is inserted from it by the script.
- `evidence_ids` / `proof_points` — legacy, ignored; do not write them.
- `gap` — unsupported requirements, for the review only.
- `opening` — one evidence-backed sentence linking the candidate's strongest
  relevant experience to the role. The wording is dynamic; do not invent a skill
  or claim. Years of experience are optional, not a mandatory opening formula.
- `company_motivation` — one company-specific sentence explaining why the
  product, business model or engineering challenge is interesting, grounded in
  the JD or verified company information. This appears in P3, not P1.
- `contribution` — the technical value the candidate can bring to this company,
  without repeating P2 achievements or metrics.

Every field that ends up in the letter is written in the JD's language. The CV is
not translated, and the letter is never machine-translated from an English draft:
write the German values directly. A German JD therefore produces German
`opening`, `company_motivation`, `contribution` and `jd_requirements`; the fixed
German skeleton and P2 come from `render.py`.

The requirement is only usable when the CV evidence shows it. Before selecting a
requirement, check that `EVIDENCE_BY_LANG[language][evidence_id]` contains its key
terms — `alignment.py` does exactly that and fails when a requirement is mapped to
evidence that does not mention it. If a must-have has no CV evidence, do not put
it in `jd_requirements`. Either
mark it as a gap or choose the next strongest requirement. A different discipline
(Java backend, Python data, ML research) cannot be bridged by wording.
