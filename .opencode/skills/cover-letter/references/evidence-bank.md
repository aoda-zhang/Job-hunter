# Evidence bank

Canonical data lives in `scripts/render.py` (`EVIDENCE_EN` / `EVIDENCE_DE`). This
file is the human view; keep both in sync.

Only three Manulife facts are selected dynamically by angle. P2 also contains a
fixed PawHaven paragraph in every letter; PawHaven is not an evidence-bank ID.
M3 (Trade Document), M4 (Playwright) and the old dynamic PawHaven proof variants
are retired.

| ID | Company | Clause | Outcomes | Used by |
|---|---|---|---|---|
| M1 | Manulife | designed and developed reusable investment transaction modules across frontend and backend for a platform serving 3.6M investors, 5,000+ advisers across 5 markets | 3.6M investors, 5,000+ advisers, 5 markets | `fullstack`, `ai` |
| M2 | Manulife | led the frontend design and migration of a specialized investment account onboarding flow, while contributing to Node.js backend API development, supporting 1,000+ new customers each month | 1,000+ customers/month | `frontend` |
| M5 | Manulife | designed a multi-agent AI engineering workflow with GitHub Copilot, covering requirements analysis, implementation, testing, code review, documentation, and architecture validation, later adopted by 3 engineering teams | 3 teams, full lifecycle | `ai` (evidence id only; the rendered sentence is `AI_EN` / `AI_DE_FULL`) |

## Selection rules

- The model picks one angle (`fullstack`, `frontend`, `ai`); the script derives
  the evidence ids from it: `fullstack → M1`, `frontend → M2`, `ai → M1 + M5`.
- P2 is fixed in `render.py`: `fullstack` = M1 + quality sentence, `frontend` =
  M2 + quality sentence, `ai` = M1 + AI sentence. PawHaven closes P2 always.
- Never write a proof sentence into the JSON; `proof_points` is ignored.
- Every number above already exists in the CV. No Newegg, no Hucai.
