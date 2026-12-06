# Evidence bank

Canonical data lives in `scripts/render.py` (`EVIDENCE`). This file is the human
view; keep both in sync.

| ID | Company | Clause (used after “I …”) | Outcomes | Best for | Caution |
|---|---|---|---|---|---|
| M1 | Manulife | designed and developed key reusable investment transaction modules within a shared multi-market architecture that enabled reuse across 5 markets | 5-market reuse | full-stack, architecture, multi-market, backend | do not add a stack list; P1 already names it |
| M2 | Manulife | led the frontend design and migration of a specialized investment account onboarding flow, while contributing to Node.js backend API development, supporting 1,000+ new customers each month | 1,000+ customers/month, frontend + Node API | full-stack, frontend, backend, delivery | do not claim full ownership of the whole platform |
| M3 | Manulife | redesigned the Trade Document generation system using a reusable component-based architecture, reducing complex report development time from ~3 days to ~1 day | ~3 days → ~1 day | architecture, quality, efficiency | do not say “PDF module” if the JD is not reporting-related |
| M4 | Manulife | introduced Playwright-based UI test automation, reducing manual regression testing from ~4 days to ~2 days per release and driving adoption across 5 markets | ~4 days → ~2 days, 5 markets | quality, testing, DevOps, efficiency | do not claim coverage percentages |
| M5 | Manulife | designed a multi-agent AI engineering workflow with GitHub Copilot, covering requirements analysis, implementation, testing, code review, documentation, and design validation, later adopted by 3 engineering teams | 3 teams, lifecycle coverage | AI, quality, collaboration | do not claim model training or LLM/RAG production |
| P1 | PawHaven | designed and built an open-source animal rescue platform from scratch, delivering 7 core modules covering rescue management, adoption, volunteer coordination, and community engagement | 0→1, 7 modules | full-stack, 0→1, product ownership, frontend, backend | label it as a personal/open-source project, not a company |
| P2 | PawHaven | designed the end-to-end system architecture around 3 independently deployable backend services, implementing automated CI/CD and production deployment across Cloudflare and Vercel | 3 services, CI/CD, production | full-stack, architecture, cloud/DevOps, 0→1 | no commercial-scale claims |
| P3 | PawHaven | built an AI-assisted engineering workflow with OpenCode, integrating requirements analysis, implementation, testing, code review, and architecture validation | full lifecycle, AI-assisted | AI, 0→1 | do not present it as production ML |

## Selection rules

- Exactly 2 Manulife ids per letter. P2 always ends with the fixed PawHaven
  sentence (with the GitHub link); the dynamic P1–P3 PawHaven proofs are retired.
- One primary angle from `requirement-angles.md`; a second angle only if the JD
  weights it equally.
- Every letter uses exactly 2 Manulife ids. Write the two P2 `proof_points` from
  them; never paste the bank clause.
- Never reuse an id in P2; P2 is capability-only.
- If two ids tell the same story (M1 and M2 both full-stack), choose the one with
  the stronger result for this JD and keep the other out.
