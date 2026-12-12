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

## 3. Fit/gap assessment

Assess the candidate's fit against the JD's must-have requirements separately, using the CV and established candidate information. Record unsupported requirements in `gap` and report them to the user. Keep this assessment out of the letter; P3 source rules are owned by `p3-guidance.md`, and fixed-paragraph rules by `structure.md`.

## 4. Select JD context for P3

- Select 2 relevant JD requirements in `jd_requirements` as role-context anchors for P3. Prefer business/domain responsibilities or the role's purpose; do not turn them into a list of technologies.
- Keep all other JD analysis in the analysis notes, not in the letter. Follow `p3-guidance.md` for how the selected context is used in P3.

## 5. Classify the P1 development responsibility

Read the responsibilities section and classify the role by its actual primary development work, not by the job title.

| Classification | Typical JD responsibilities | Fixed phrase in English | Fixed phrase in German |
|---|---|---|---|
| Full-stack development | Develop both frontend and backend; deliver features end to end; take features from requirements through release | `end-to-end delivery` | `End-to-End-Bereitstellung` |
| Backend development | Develop backend services or APIs; maintain backend systems; collaborate with frontend developers; develop or maintain microservices | `backend servers` | `Backend-Server` |
| Frontend development | Develop frontend applications; build UI and user interactions; collaborate with backend developers | `frontend applications` | `Frontend-Anwendungen` |

Use exactly one category:
- Backend work does not become full-stack merely because the developer collaborates with frontend developers; frontend work does not become full-stack merely because the developer collaborates with backend developers.
- Microservices belong to backend development. There is no separate microservices category.
- Choose full-stack only when the JD establishes development across both frontend and backend, or explicit end-to-end feature delivery from requirements through release.
- Do not create alternative phrases or combine categories.

Also derive `company_business_or_product` from verified company/product information. For recruitment or intermediary companies, refer to clients' platforms/products only if the JD explicitly says the role works on client systems.


## 6. Output of this step

- Complete JD capture and ranked requirements.
- Populate the language, fluent-German, `jd_requirements`, `gap` and `job_responsibility` fields according to `fields.md`.
- Save the complete posting as `jd.txt` next to the letter. The alignment gate requires it. If the posting cannot be fetched, reuse another city's JD only when company and role are confirmed identical; otherwise set `jd_unverified` and stop.
- Company research, `company_business_or_product` and `contribution` are completed in the P3 step using `p3-guidance.md`.
