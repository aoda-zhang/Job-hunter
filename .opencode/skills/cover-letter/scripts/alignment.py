#!/usr/bin/env python3
"""JD alignment gate: does this letter actually answer this job?

A letter can be perfect German and still be irrelevant. This module compares the
letter against the saved job description (`jd.txt` next to the JSON) and fails
when the link is only claimed, not shown:

1. each `jd_requirement` is grounded in the JD text (>= 60% of its content words);
2. `core_tech` appears in the JD (no stack the posting never asked for);
3. the recorded `p3_review.jd_role_evidence` is an exact excerpt from `jd.txt`.

P2 is fixed and is not scored against the JD. P3 capability anchors are defined from P2, while their selection rationale is reviewed semantically.

Token matching is prefix/containment based so German compounds work
(`Architektur` ~ `Softwarearchitektur`, `Produktiv` ~ `Produktiv-Deployment`).
"""
from __future__ import annotations

import json
import re
from pathlib import Path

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

    jd_tokens = content_tokens(jd_text)

    requirements = [normalize(r) for r in (data.get("jd_requirements") or []) if normalize(r)]
    if len(requirements) != 2:
        return [f"jd_requirements must contain exactly 2 grounded requirements (got {len(requirements)})"]

    # These requirements ground role context for P3. Anchor selection is a
    # separate capability-mapping step based on fixed P2 anchors and this context.
    for index, requirement in enumerate(requirements):
        req_tokens = content_tokens(requirement)
        if not req_tokens:
            issues.append(f"jd_requirements[{index}] has no content words")
            continue
        grounded = covers(req_tokens, jd_tokens)
        ratio = len(grounded) / len(req_tokens)
        if ratio < 0.6 or (len(req_tokens) <= 2 and len(grounded) < len(req_tokens)):
            missing = [t for t in req_tokens if t not in grounded]
            issues.append(
                f"jd_requirements[{index}] is not grounded in the JD "
                f"({ratio:.0%}): missing {missing}"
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

    # Ground the recorded role evidence directly in the full JD. Do not use
    # simple keyword overlap between the final P3 prose and JD requirements as
    # a semantic quality verdict; that would reject valid paraphrases and reward
    # shallow keyword stuffing.
    review = data.get("p3_review") if isinstance(data.get("p3_review"), dict) else {}
    role_evidence = normalize(review.get("jd_role_evidence"))
    normalized_jd = normalize(jd_text).casefold()
    if not role_evidence:
        issues.append("p3_review.jd_role_evidence is required for role alignment")
    elif role_evidence.casefold() not in normalized_jd:
        issues.append("p3_review.jd_role_evidence is not an exact excerpt from jd.txt")

    return issues


if __name__ == "__main__":
    import sys

    path = Path(sys.argv[1])
    payload = json.loads(path.read_text(encoding="utf-8"))
    problems = check_alignment(payload, path.parent)
    for problem in problems:
        print("-", problem)
    raise SystemExit(1 if problems else 0)
