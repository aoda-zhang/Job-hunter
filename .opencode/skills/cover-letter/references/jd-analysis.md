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

This fit/gap assessment must not feed P3. P3 must not consult the CV or use
candidate projects, achievements or skills as its source material. P2 remains
fixed and is never selected, scored, mapped, rewritten or tailored based on JD
requirements.

## 4. Select JD context for P3

- Select 2 relevant JD requirements in `jd_requirements` as role-context
  anchors for P3. Prefer business/domain responsibilities or the role's
  purpose; do not turn them into a list of technologies.
- P3 is written from company research plus the role context in the JD. Do not
  use the CV, Manulife projects, PawHaven or any P2 sentence as P3 source
  material. P2 is fixed and excluded from JD-alignment evaluation.
- For the company research and P3 structure, follow `p3-guidance.md`.
- Keep the separate CV-to-JD fit/gap assessment in the review notes and report
  unsupported must-have requirements to the user. Never transfer those gaps
  or candidate evidence into P3.
- Keep all other JD analysis in the analysis notes, not in the letter.

## 5. Classify the P1 development responsibility

Read the responsibilities section and classify the role by its actual primary development work, not by the job title.

| Classification | Typical JD responsibilities | Fixed phrase in English | Fixed phrase in German |
|---|---|---|---|
| Full-stack development | Develop both frontend and backend; deliver features end to end; take features from requirements through release | `end-to-end delivery` | `End-to-End-Bereitstellung` |
| Backend development | Develop backend services or APIs; maintain backend systems; collaborate with frontend developers; develop or maintain microservices | `RESTful backend servers` | `RESTful-Backend-Server` |
| Frontend development | Develop frontend applications; build UI and user interactions; collaborate with backend developers | `frontend applications` | `Frontend-Anwendungen` |

Use exactly one category:
- Backend work does not become full-stack merely because the developer collaborates with frontend developers; frontend work does not become full-stack merely because the developer collaborates with backend developers.
- Microservices belong to backend development. There is no separate microservices category.
- Choose full-stack only when the JD establishes development across both frontend and backend, or explicit end-to-end feature delivery from requirements through release.
- Do not create alternative phrases or combine categories.

Also derive `company_business_or_product` from verified company/product information. For recruitment or intermediary companies, refer to clients' platforms/products only if the JD explicitly says the role works on client systems.

## 6. Output of this step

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
- `job_responsibility` — exactly one fixed phrase from the P1 responsibility classification above, in the letter language.
- `company_business_or_product` — the verified company business/product/platform context used in P1.
- `company_model` — the JD phrase for how the company works.
- `value_offer` — what you bring to that model (e.g. end-to-end ownership).
- `contribution` — the complete company-specific P3 paragraph: what about the
  company's business or product interests you and what broad value you could
  contribute. No CV-derived project details, technology list or repeated P2 proof.

Every field that ends up in the letter is written in the JD's language. The CV is
not translated, and the letter is never machine-translated from an English draft:
write the German values directly. A German JD therefore produces German
`company_model`, `value_offer`, `contribution` and `jd_requirements`; the fixed
German skeleton and P2 come from `render.py`.

Select requirements that genuinely describe the role and company context, not
requirements that happen to match a fixed P2 sentence. Do not use candidate-CV
fit or technology matching to construct P3. Company-specific facts must be
verified from company sources; do not infer unreported company problems or
claim personal experience that has not been established elsewhere.
