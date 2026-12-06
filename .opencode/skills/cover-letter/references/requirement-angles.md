# Requirement angles → 2 Manulife + fixed PawHaven

Every letter uses exactly **2 Manulife ids**, chosen by the JD. The Manulife pair
carries scale/enterprise proof. P2 then ends with the fixed PawHaven sentence
(with GitHub link); the dynamic PawHaven proof is retired. Neither is a copy of a
CV bullet: each Manulife proof is rewritten as **JD requirement → evidence →
result → value**.

Global rules:

- Exactly 2 Manulife evidence ids: `M1`–`M5`. No Newegg, no Hucai.
- P2 has 2 `proof_points`, written for this JD, followed by the fixed PawHaven
  sentence; `evidence_ids` only documents which CV facts they are based on.
- The 2 proof points must cover the JD's top 2 priorities, not two variants of
  the same skill.
- Every number must exist in the CV.

| # | Angle | JD signals | Manulife pair | PawHaven add-on | Direction (rewrite, do not copy) | Avoid |
|---|---|---|---|---|---|---|
| 1 | Full-stack delivery | full-stack, end-to-end, frontend + backend, concept to production | M1 + M2 | P2 | reusable modules across frontend/backend + onboarding with Node API + 3 services with CI/CD | listing React/TS/Node again |
| 2 | Architecture | architecture, domain modelling, modernisation, maintainability, scalability | M1 + M3 | P2 | multi-market reuse + component-based redesign 3→1 + 3 independently deployable services | claiming company-wide architecture |
| 3 | Engineering quality | automated testing, code review, regression, CI, efficiency | M4 + M3 | P2 | Playwright 4→2 days + report 3→1 + CI/CD deployment | coverage percentages |
| 4 | AI-assisted engineering | AI tools in the SDLC, Copilot/Cursor, productivity, AI platform | M5 + M4 | P3 | multi-agent Copilot workflow adopted by 3 teams + testing + OpenCode lifecycle | model training / LLM production |
| 5 | Frontend / microfrontend | React, TypeScript, microfrontends, design systems | M1 + M2 | P1 | frontend modules inside an architecture + onboarding migration + 7-module product | design-token story (not in Manulife CV) |
| 6 | 0→1 / product ownership | greenfield, founding engineer, build from scratch | M1 + M2 | P1 | modules + onboarding + from-scratch product with 7 modules | commercial-scale claims |
| 7 | Cloud / DevOps / CI-CD | AWS/Azure, containers, Kubernetes, CI/CD, monitoring | M4 + M1 | P2 | automation across markets + platform delivery + CI/CD on Cloudflare/Vercel | deep Kubernetes/Terraform claims |
| 8 | Consulting / client delivery | client projects, stakeholders, requirements, varied products | M1 + M2 | P2 | multi-market delivery + 1,000+ customers + services for a real product | formal consulting claims |
| 9 | Backend / APIs / data | Node.js, NestJS, REST, microservices, data models | M1 + M2 | P2 | backend modules + Node API + 3 services | PostgreSQL |
| 10 | Cross-team collaboration | mentoring, adoption, knowledge sharing, guilds | M5 + M4 | P3 | 3-team adoption + 5-market rollout + OpenCode workflow | formal mentoring claims |
| 11 | Investment / fintech | investment platform, trading, asset management | M1 + M3 | P2 | transaction modules + Trade Document + services | regulatory/trading-strategy claims |

## Turning a CV bullet into a proof point

Do not paste the bank clause. Rewrite it for this JD:

1. Start from the JD requirement, not from the CV bullet.
2. Keep the fact and the number.
3. Change the verb/noun to the JD's language (client, architecture, delivery,
   quality, ownership).
4. End with the value for this company, not a self-description.

Example, full-stack angle for a consulting role:

- Bank M1: “designed and developed key reusable investment transaction modules
  within a shared multi-market architecture … 5 markets”
- Proof point: “At Manulife, I built reusable transaction modules across frontend
  and backend for a platform that now reuses them in five markets.”
- Bank M2: “led the frontend design and migration … Node.js backend API … 1,000+
  customers”
- Proof point: “I also led the frontend migration of an account onboarding flow
  and contributed the Node.js API behind it, which now serves 1,000+ new
  customers each month.”
- Bank P2: “3 independently deployable services, CI/CD, Cloudflare + Vercel”
- Proof point: “Outside work, I built PawHaven, an open-source platform, and
  designed its full-stack architecture around three independently deployable
  services, with CI/CD and production deployment on Cloudflare and Vercel.”

The proof point may reuse key nouns (transaction modules, onboarding, services)
but must not repeat a 10-word sequence from the CV bullet. `check_letter.py`
enforces this.
