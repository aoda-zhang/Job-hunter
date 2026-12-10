# P3 — Hybrid company alignment and potential contribution

P3 uses a fixed personal Foundation followed by two dynamic, evidence-led
sentences. Its purpose is to connect the candidate's established capabilities
to this specific company's product or business and this specific role.

**P3 is not a second CV paragraph.** P2 remains immutable in the rendered
letter. The model may use the three capability anchors derived from P2 to
select a relevant value direction, but must not repeat P2 projects, employers,
achievements, metrics, proof points or technology details in P3.

## 1. Immutable Foundation + two dynamic sentences

P3 has exactly three sentence functions:

1. **Fixed Foundation — never rewrite, translate freely, or tailor.**
   - English: "I am particularly interested in building software products that solve complex business problems through thoughtful engineering and a strong focus on user needs."
   - German: "Ich interessiere mich besonders für Softwareprodukte, die komplexe geschäftliche Probleme durch durchdachte technische Ansätze und einen klaren Fokus auf Nutzerbedürfnisse lösen."
2. **Dynamic Company Alignment — Sentence 2.** Name the company and identify a concrete, verified aspect of its product, service, customer environment, operating model or domain. Explain why that aspect is interesting. This sentence must be grounded in the official company source and must connect naturally to the Foundation.
3. **Dynamic Potential Contribution — Sentence 3.** Explain the broad product, workflow, customer or engineering value that could be contributed in this specific role. Connect it to the selected capability anchor(s), the company's verified context and the JD's actual responsibilities. Describe potential future value; do not claim results already achieved at this company.

The English and German Foundation strings above are immutable constants.
Do not ask the model to paraphrase them. The two dynamic sentences must be
written directly in the JD's language.

**Length budget:** English 60–85 words (60–75 when the A2 sentence is included
in P4); German 30–45 words (25–35 with the A2 sentence). The renderer's DIN
5008 bottom-margin check remains the hard page limit. If space is short,
tighten only the two dynamic sentences; never alter the Foundation or fixed
paragraphs.

## 2. Capability Anchors — select one or two

The anchor definitions are fixed and grounded only in the immutable P2:

| ID | Anchor | Capability represented | P2 evidence |
|---|---|---|---|
| A | Product Engineering | End-to-end delivery of complex product/business modules and maintainable product capabilities | Manulife investment transaction modules |
| B | AI Integration | Applying AI to practical engineering workflows, automation and delivery efficiency | GitHub Copilot multi-agent engineering workflow |
| C | Product Thinking | Independent product design, full-stack ownership and solving user needs | PawHaven |

Before drafting Sentence 2 or 3, select **one or two** anchors based on the
company's verified business/product context and the JD's role responsibilities.

Rules:
- Selection is contextual, not hard-coded by industry. Sector examples are
  hints only; never select an anchor from an industry label alone.
- Do not select all three by default.
- Do not force B into a role simply because the JD mentions AI.
- Do not infer capabilities beyond the anchor definitions and their P2 evidence.
- Record the selected IDs and a concise rationale in `p3_review`.
- Anchor selection is an internal reasoning aid. Do not print anchor IDs,
  rationale, or P2 evidence in the cover letter.

The anchors are capability mappings, not permission to retell P2. For example,
selecting A allows the P3 contribution to focus on dependable product
capabilities; it does not allow mentioning Manulife or investment modules.

## 3. Research and evidence

Use the lightweight 3–5 minute process:

1. Inspect one relevant page on the official company website (homepage, About,
   Product, Platform, Solutions, Industries or Services).
2. Read the relevant JD context to understand the role's relationship to the
   company's product or business.
3. Stop when those two sources provide enough evidence.

Do not search customer stories, case studies, news, press releases, blogs,
LinkedIn posts or external coverage for routine applications. Do not browse
multiple official pages when one provides sufficient context.

Record in `p3_review`:
- `company_evidence`: a concise, source-faithful fact or short quotation
  supporting Sentence 2;
- `company_source_url`: the exact official company page URL;
- `jd_role_evidence`: a short verbatim excerpt from the JD supporting the
  role-specific contribution; `alignment.py` verifies it appears in `jd.txt`.
- `anchor_rationale`: why the selected anchor(s) fit this company and role.

Do not invent company facts, customers, market position, product capabilities,
business problems, strategic priorities or candidate experience. If the
official site offers limited information, use the clearest verified detail and
the JD's role context. If neither provides enough reliable context, stop and
flag the research gap rather than fabricate a specific paragraph.

## 4. Generation sequence

1. Read the immutable Foundation for the JD language.
2. Read the fixed A/B/C anchor definitions.
3. Research the official company page and the JD.
4. Select one or two anchors and record the rationale.
5. Write Sentence 2: company name + verified company/product detail + genuine
   reason for interest.
6. Write Sentence 3: potential value tied to the selected anchor(s), company
   context and JD responsibilities.
7. Assemble the exact Foundation + Sentence 2 + Sentence 3.
8. Run the P3 structural/provenance checks and the semantic review below.
9. If review fails, regenerate **P3 only**. Do not alter P1, P2, P4, company
   metadata, JD capture or any approved letter content.

## 5. What P3 must and must not contain

Must contain:
- The exact immutable Foundation sentence in the JD's language.
- The company name in the dynamic company-alignment sentence.
- At least one concrete company detail traceable to the official source.
- A clear reason that the specific detail interests the candidate.
- A plausible contribution tied to the selected anchor(s) and JD role context.
- Three sentences total: one fixed, two dynamic.

Must not contain:
- A second version of P2 or references to Manulife, PawHaven or GitHub Copilot.
- P2 metrics or proof points (millions of investors, 5 markets, 3 teams).
- A technology-stack list or repeated technical details from P1/P2.
- CV-derived project history, achievements or unsupported specialist claims.
- Invented company challenges or claims about what the company urgently needs.
- Generic praise without a specific company/product detail and reason.
- Encyclopedia facts (founding year, office locations, employee count) unrelated
  to the reason for interest or contribution.

## 6. Semantic quality review — all must pass

Review the assembled P3 against the fixed P2, the official company evidence and
the full JD:

| Gate | Pass condition |
|---|---|
| Foundation integrity | Sentence 1 exactly matches the language-specific fixed sentence |
| Company specificity | Sentence 2 names the company and contains a verifiable product/business detail |
| Genuine interest | Sentence 2 explains why that specific detail is interesting |
| Capability consistency | The value direction is supported by at least one selected P2 capability anchor |
| Role relevance | Sentence 3 responds to actual responsibilities or product context in the JD |
| No P2 repetition | No repeated project names, employers, metrics, proof points or detailed technologies |
| No unsupported claims | No invented company facts, needs, candidate experience or achieved outcomes |
| Natural flow | Foundation → company interest → potential contribution reads as one coherent argument |

A keyword overlap is not sufficient evidence of quality. The reviewer must
check the meaning of the paragraph against all three sources. If any gate fails,
regenerate only the two dynamic sentences (or the full P3 while preserving the
immutable Foundation) and review again. Do not pass a paragraph merely because
it shares vocabulary with `jd_requirements`.

## 7. Reference example — Few&Far

> I am particularly interested in building software products that solve complex business problems through thoughtful engineering and a strong focus on user needs. Few&Far's ambition to rebuild the accounting stack as an AI-native platform particularly interests me because it applies AI to improve how accounting firms manage complex operational workflows. I would welcome the opportunity to contribute to product capabilities that make accounting processes more efficient, reliable and intuitive for their users.

This is a structure example, not a reusable company template. The second and
third sentences must be re-researched and rewritten for every employer.

