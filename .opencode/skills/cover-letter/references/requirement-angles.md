# Requirement angles → fixed P2

The model decides one thing about the JD: which of three focuses it is. The
script then inserts a fixed P2. No proof sentence is written per JD, so the same
focus always produces the same P2 across letters.

Global rules:

- Exactly three angles: `fullstack`, `frontend`, `ai`.
- Full-stack means the JD hires for end-to-end delivery (frontend + backend,
  concept to production), not merely that React appears in it.
- A pure **Node.js backend** role maps to `fullstack` (it uses the same M1
  module bullet + quality sentence). Other pure backend stacks are mapped to the
  closest of the three; the role title and the two `jd_requirements` decide, not
  keyword presence.
- Every number in P2 already exists in the CV.
- P2 always ends with the fixed PawHaven paragraph (GitHub link). It explicitly
  demonstrates independent delivery from product concept through frontend and
  backend implementation, and communicates the user's personal motivation for
  the animal-rescue project. It is never removed or made conditional.
- P2 begins with `At Manulife,` in English and `Bei Manulife` in German.
  Newegg and Hucai are never mentioned.

| Angle | JD signals | Fixed P2 (script) |
|---|---|---|
| `fullstack` | full-stack, end-to-end, frontend + backend, Node.js backend services, concept to production | M1 transaction-module bullet + quality sentence + PawHaven |
| `frontend` | frontend/UI ownership, React/TypeScript, design systems | M2 onboarding/migration bullet + quality sentence + PawHaven |
| `ai` | AI tools in the SDLC, Copilot/agents, AI product work | M1 transaction-module bullet + multi-agent Copilot bullet + PawHaven |

The model still writes the JD-specific fields: `opening`, `company_motivation`,
`contribution`, `core_tech`, the two `jd_requirements` and their
`requirement_map`. P2 evidence/PawHaven, P1 source sentence, P4 shell, salutation,
closing and paragraph order are controlled by `render.py`.

`check_letter.py` keeps every existing rule (one page, word limits, language
match, JD alignment, no banned phrases, P3 company-specific). The only relaxations
are: the second P2 sentence may be the quality statement (no number), and the
single-bullet angles map both JD requirements to that one bullet.
