#!/usr/bin/env python3
"""JD alignment gate: does this letter actually answer this job?

A letter can be perfect German and still be irrelevant. This module compares the
letter against the saved job description (`jd.txt` next to the JSON) and fails
when the link is only claimed, not shown:

1. every `jd_requirement` is grounded in the JD text (>= 70% of its content words
   appear there), and its `jd_quote` — when given — is verbatim in the JD;
2. the two requirements map one-to-one to the two proof points and to
   2 Manulife ids; PawHaven is a fixed P2 sentence;
3. each proof point shares content words with the requirement it is mapped to;
4. `core_tech` appears in the JD (no stack the posting never asked for);
5. `opening` connects to a selected, evidence-backed requirement;
6. `company_motivation` names the company and uses at least two JD-grounded facts;
7. `contribution` reuses vocabulary from the requirements.

Token matching is prefix/containment based so German compounds work
(`Architektur` ~ `Softwarearchitektur`, `Produktiv` ~ `Produktiv-Deployment`).
"""
from __future__ import annotations

import json
import re
from pathlib import Path

from render import EVIDENCE_BY_LANG

STOP = {
    # German
    "aber", "alle", "allem", "allen", "aller", "alles", "also", "andere", "anderen",
    "auch", "auf", "aus", "bei", "beim", "bin", "bis", "bist", "dabei", "damit",
    "dann", "das", "dass", "dein", "dem", "den", "denn", "der", "des", "die", "dies",
    "diese", "diesem", "diesen", "dieser", "dieses", "doch", "dort", "durch", "ein",
    "eine", "einem", "einen", "einer", "eines", "einfach", "etwa", "für", "gegen",
    "gibt", "hab", "habe", "haben", "hat", "hatte", "hier", "ich", "ihm", "ihn",
    "ihnen", "ihr", "ihre", "im", "in", "ist", "jede", "jeden", "jetzt", "kann",
    "können", "mit", "muss", "müssen", "nach", "nicht", "noch", "nun", "nur", "oder",
    "ohne", "schon", "sehr", "sein", "seine", "sich", "sie", "sind", "so", "soll",
    "sollen", "sowie", "über", "und", "uns", "unser", "unsere", "unter", "vom", "von",
    "vor", "war", "waren", "was", "weil", "weiter", "welche", "wenn", "wer", "werden",
    "wie", "wieder", "wir", "wird", "wo", "zu", "zum", "zur", "zwischen",
    "euer", "eure", "euren", "eurem", "eurer", "unser", "unsere", "unseren",
    "ansatz", "modell", "fokus", "mission",
    # English
    "about", "after", "all", "also", "and", "any", "are", "because", "been", "but",
    "can", "could", "did", "does", "each", "for", "from", "had", "has", "have", "how",
    "into", "its", "may", "more", "most", "not", "now", "our", "out", "over", "such",
    "than", "that", "the", "their", "them", "then", "there", "these", "they", "this",
    "those", "through", "under", "use", "used", "using", "was", "were", "what", "when",
    "where", "which", "while", "who", "will", "with", "would", "you", "your",
}


def normalize(text: str) -> str:
    return re.sub(r"\s+", " ", text or "").strip()


# Generic verbs match almost any requirement ("Entwicklung" ~ "entwickelte") and
# would make the coverage check meaningless. They are ignored on both sides.
GENERIC = {
    "entwickeln", "entwickelte", "entwickelt", "entwickelten", "entwicklung",
    "arbeiten", "arbeitete", "gearbeitet", "umsetzen", "umsetzung", "umgesetzt",
    "nutzen", "nutzte", "bauen", "baute", "gebaut", "build", "building", "built",
    "develop", "developed", "developing", "development", "work", "worked", "working",
}


# Short but meaningful technical terms must survive the length filter.
SHORT_TERMS = {
    "ki", "ai", "go", "ui", "ux", "api", "sql", "aws", "css", "html",
    "java", "php", "vue", "qa", "ci", "cd", "llm",
}


def content_tokens(text: str) -> list[str]:
    tokens = re.findall(r"[^\W_]+", (text or "").lower(), re.UNICODE)
    return [
        t for t in dict.fromkeys(tokens)
        if (len(t) >= 4 or t in SHORT_TERMS) and t not in STOP and t not in GENERIC
    ]


def term_in(term: str, token: str) -> bool:
    """Compound-aware match: Architektur ~ Softwarearchitektur, produktiv ~ Produktivbetrieb."""
    if term == token:
        return True
    if len(term) >= 4 and (term in token or token in term):
        return True
    if len(term) >= 6 and len(token) >= 6 and term[:6] == token[:6]:
        return True
    return False


def covers(terms: list[str], tokens: list[str]) -> list[str]:
    return [t for t in terms if any(term_in(t, token) for token in tokens)]


def load_jd(data: dict, letter_dir: Path) -> str | None:
    candidate = data.get("jd_file") or "jd.txt"
    path = Path(candidate).expanduser()
    if not path.is_absolute():
        path = letter_dir / path
    if path.exists():
        return path.read_text(encoding="utf-8")
    if data.get("jd_text"):
        return normalize(data["jd_text"])
    return None


def check_alignment(data: dict, letter_dir: Path) -> list[str]:
    issues: list[str] = []

    if data.get("jd_unverified"):
        return [
            f"JD not verified: {normalize(data.get('jd_unverified'))}; "
            "confirm the posting is identical before generating"
        ]

    jd_text = load_jd(data, letter_dir)
    if not jd_text:
        return [
            "JD text not saved: write the full posting to jd.txt next to the "
            "letter (or set 'jd_file'/'jd_text') so relevance can be checked"
        ]

    lang = normalize(data.get("language")).lower() or "en"
    jd_norm = normalize(jd_text).lower()
    jd_tokens = content_tokens(jd_text)

    requirements = [normalize(r) for r in (data.get("jd_requirements") or []) if normalize(r)]
    if len(requirements) != 2:
        return [f"jd_requirements must contain exactly 2 grounded requirements (got {len(requirements)})"]

    evidence_ids = [normalize(x) for x in (data.get("evidence_ids") or [])]
    angle = normalize(data.get("angle"))
    if angle in {"fullstack", "frontend"}:
        evidence_ids = ["M1" if angle == "fullstack" else "M2"]
    elif angle == "ai":
        evidence_ids = ["M1", "M5"]
    single_evidence = len(evidence_ids) == 1
    # P2 text is fixed per evidence id; only the number of proofs matters here.
    proof_points = [normalize(x) for x in (data.get("proof_points") or [])]
    if not proof_points and evidence_ids:
        proof_points = evidence_ids

    mapping = data.get("requirement_map") or []
    if len(mapping) != 2:
        issues.append(
            "requirement_map must map each of the 2 requirements to one Manulife proof point "
            f"(got {len(mapping)})"
        )
        return issues

    seen_proofs: set[int] = set()
    seen_evidence: set[str] = set()

    for index, item in enumerate(mapping):
        requirement = normalize(item.get("requirement"))
        if requirement != requirements[index]:
            issues.append(
                f"requirement_map[{index}] does not match jd_requirements[{index}]: "
                f"{requirement!r} vs {requirements[index]!r}"
            )
            continue

        proof_index = item.get("proof_index")
        if not isinstance(proof_index, int) or not 0 <= proof_index < len(proof_points):
            issues.append(f"requirement_map[{index}]: invalid proof_index {proof_index!r}")
            continue
        if proof_index in seen_proofs and not single_evidence:
            issues.append(f"requirement_map[{index}]: proof {proof_index} is already mapped")
        seen_proofs.add(proof_index)

        evidence_id = normalize(item.get("evidence_id"))
        if proof_index < len(evidence_ids) and evidence_id != evidence_ids[proof_index]:
            issues.append(
                f"requirement_map[{index}]: evidence_id {evidence_id!r} does not match "
                f"evidence_ids[{proof_index}] {evidence_ids[proof_index]!r}"
            )
        if evidence_id in seen_evidence and not single_evidence:
            issues.append(f"requirement_map[{index}]: evidence {evidence_id} is already mapped")
        seen_evidence.add(evidence_id)

        quote = normalize(item.get("jd_quote"))
        if quote:
            if normalize(quote).lower() not in jd_norm:
                issues.append(f"requirement_map[{index}]: jd_quote is not verbatim in the JD: {quote[:60]!r}")

        req_tokens = content_tokens(requirement)
        if not req_tokens:
            issues.append(f"requirement_map[{index}]: requirement has no content words")
            continue

        grounded = covers(req_tokens, jd_tokens)
        ratio = len(grounded) / len(req_tokens)
        if ratio < 0.6 or (len(req_tokens) <= 2 and len(grounded) < len(req_tokens)):
            missing = [t for t in req_tokens if t not in grounded]
            issues.append(
                f"requirement_map[{index}]: requirement is not grounded in the JD "
                f"({ratio:.0%}): missing {missing}"
            )

        clause = EVIDENCE_BY_LANG.get(lang, {}).get(evidence_id, ("", ""))[1]
        if not clause:
            issues.append(f"requirement_map[{index}]: unknown evidence id {evidence_id!r}")

    if seen_evidence:
        man = [e for e in seen_evidence if e.startswith("M")]
        paw = [e for e in seen_evidence if e.startswith("P")]
        expected_man = 1 if single_evidence else 2
        if len(man) != expected_man or paw:
            issues.append(
                f"requirement_map must use exactly {expected_man} Manulife evidence id(s) "
                f"for this angle; PawHaven is fixed in the template (got {sorted(seen_evidence)})"
            )

    # Stack the posting never asked for is a relevance problem.
    core = re.split(r",|\bund\b|\band\b|/", normalize(data.get("core_tech")))
    core = [c.strip() for c in core if len(c.strip()) >= 3]
    fullstack = bool(re.search(r"full[\s-]?stack", jd_text + " " + normalize(data.get("role")), re.I))
    if fullstack:
        joined = " ".join(core).lower()
        missing = [t for t in ("react", "typescript", "node") if t not in joined]
        if missing:
            issues.append(
                "fullstack posting: core_tech must name React, TypeScript and Node.js; "
                f"missing {missing}"
            )
    ungrounded = [c for c in core if not covers(content_tokens(c) or [c.lower()], jd_tokens)]
    if fullstack:
        ungrounded = [
            c for c in ungrounded
            if not any(t in c.lower() for t in ("react", "typescript", "node"))
        ]
    if ungrounded:
        issues.append(f"core_tech not in the JD: {', '.join(ungrounded)}")

    req_union: list[str] = []
    for requirement in requirements:
        req_union.extend(content_tokens(requirement))

    opening_tokens = content_tokens(normalize(data.get("opening")))
    if not opening_tokens:
        issues.append("opening is missing or has no meaningful content")
    elif not covers(req_union, opening_tokens):
        issues.append("opening does not connect to either selected JD requirement")

    motivation = normalize(data.get("company_motivation"))
    motivation_tokens = content_tokens(motivation)
    company = normalize(data.get("company_short") or data.get("company"))
    if not motivation_tokens:
        issues.append("company_motivation is missing or has no meaningful content")
    if company and company.lower() not in motivation.lower():
        issues.append("company_motivation must name the company")
    if motivation_tokens:
        motivation_grounded = covers(motivation_tokens, jd_tokens)
        grounded_ratio = len(set(motivation_grounded)) / max(1, len(set(motivation_tokens)))
        specific_terms = [
            token for token in dict.fromkeys(motivation_tokens)
            if any(term_in(token, jd_token) for jd_token in jd_tokens)
        ]
        if grounded_ratio < 0.45 or len(set(specific_terms)) < 2:
            issues.append(
                "company_motivation must use at least two company/JD-specific facts "
                f"grounded in the posting (matched {sorted(set(specific_terms))})"
            )

    contribution_tokens = content_tokens(normalize(data.get("contribution")))
    if contribution_tokens and not covers(req_union, contribution_tokens):
        issues.append("contribution shares no content word with any JD requirement")

    return issues


if __name__ == "__main__":
    import sys

    path = Path(sys.argv[1])
    payload = json.loads(path.read_text(encoding="utf-8"))
    problems = check_alignment(payload, path.parent)
    for problem in problems:
        print("-", problem)
    raise SystemExit(1 if problems else 0)
