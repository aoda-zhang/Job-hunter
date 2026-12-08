# Cover letter review

Review each generated letter in two passes: automated checks first, then a
human read against the complete JD and the German cover-letter guidance in
[JACVault's Anschreiben guide](https://jacvault.de/en/guides/german-cover-letter-anschreiben/).
The guide is editorial guidance, not a legal or mandatory DIN rule.

## 1. Mechanical checks

```bash
python3 .opencode/skills/cover-letter/scripts/check_letter.py <cover-letter.json>
```

The script checks language/JD-language match, required fields, role suffix,
Manulife evidence ids, P2 structure, fixed PawHaven paragraph, result-bearing
proof, two JD requirements, one-page layout, word count, grammar, banned
phrases, language purity, no Newegg/Hucai, repeated phrases, personalised
salutation, P1 opening/source rendering, P3 company motivation and technical
contribution, and PDF freshness.

For a batch, run `scripts/check_batch.py <run-folder>` as well: it fails when
two letters in the same run share the same P3.

## 2. JD alignment gate

`scripts/alignment.py` checks that the letter answers this specific posting:

| Check | Fails when |
|---|---|
| Requirement grounding | a selected `jd_requirement` is not grounded in `jd.txt` |
| Verbatim quote | the `jd_quote` is not literally in the JD |
| Evidence support | mapped Manulife evidence does not support the requirement |
| One-to-one mapping | requirement, proof index or evidence mapping is invalid |
| Core stack | `core_tech` mentions a technology the posting does not ask for |
| Opening relevance | `opening` does not connect to a selected, evidence-backed requirement |
| Company motivation | `company_motivation` does not use company-specific facts grounded in the JD |
| Contribution | `contribution` does not connect to a selected requirement |

`jd.txt` is mandatory: a letter without the saved posting fails because
relevance cannot be checked against memory.

## 3. Human content review

| # | Check | Pass condition | Fail example |
|---|---|---|---|
| 1 | Opening strength | First sentence gives the strongest credible match to the role | Generic biography or technology list |
| 2 | Experience years | 9+ years appear only when they strengthen the seniority match; stated as overall software-engineering experience | Implying 9 years of Java/backend experience without evidence |
| 3 | Job source | Short source sentence identifies where the vacancy was found | Long explanation of how the ad was discovered |
| 4 | Why you | Manulife proof is concrete, relevant and result-bearing | Unsupported skills or generic responsibility list |
| 5 | PawHaven | Always retained; clearly shows independent product-to-frontend/backend delivery and personal motivation | Removing it, making it optional, or describing it only as an animal-rescue idea |
| 6 | Why this company | Company motivation uses a real product, business-model or engineering fact | Generic praise that works for any company |
| 7 | Contribution | Explains how proven engineering experience can help with the company's actual work | Repeating P2 or claiming an unsupported domain/technology |
| 8 | Narrative flow | P1 role fit → P2 proof → P3 company motivation/value → P4 practical close | Four disconnected template paragraphs |
| 9 | Tone | Direct, factual, confident and restrained | Empty self-praise, exaggerated claims, excessive gratitude |
| 10 | Layout | One A4 page with whitespace and DIN 5008 geometry | Crowded page or signature crossing the bottom margin |

## 4. Language and format

| Check | Pass condition |
|---|---|
| Language | Letter language follows the JD language |
| No mixed letter | No English fixed sentences in German letters or vice versa |
| German quality | Natural German phrasing; no literal machine translation |
| Salutation | Use a named contact when reliably available; never guess gender |
| Subject | Exact role title, with gender suffix removed |
| Salary | Include only when the JD asks |
| Work eligibility | State valid German work authorisation accurately; do not imply sponsorship is needed |

## Red flags

- P1 begins with `My name is`, `I am applying for`, or another generic statement.
- The opening claims experience in a technology or domain not supported by the CV.
- 9+ years is incorrectly presented as experience in a particular framework or backend stack.
- PawHaven is missing or its end-to-end delivery and motivation are obscured.
- P3 could be reused unchanged for another company.
- The same achievement, metric or stack list is repeated across paragraphs.
- The letter includes unsupported Java, Spring, PostgreSQL, Python, ML research,
  formal mentoring or consulting claims.
- A location such as `Hannover region` appears in the address block.
- Newegg or Hucai appears anywhere.
- Salary is included when the JD does not request it.

## If a check fails

1. Fix the JSON, not the PDF.
2. Re-render.
3. Run the script again.
4. Re-read P1, P2, P3 and the transitions. The letter is done only when every
   paragraph answers its own question and the whole letter reads as one argument.
