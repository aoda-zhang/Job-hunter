"""Validation for the versioned hybrid P3 format.

The checks here are deliberately structural and provenance-oriented. They do not
pretend to replace the model's semantic review of company fit or factual accuracy.
"""
from __future__ import annotations

import re

P3_VERSION = "hybrid_v1"

FOUNDATION = {
    "en": (
        "I am particularly interested in building software products that solve "
        "complex business problems through thoughtful engineering and a strong "
        "focus on user needs."
    ),
    "de": (
        "Ich interessiere mich besonders für Softwareprodukte, die komplexe "
        "geschäftliche Probleme durch durchdachte technische Ansätze und einen klaren Fokus auf "
        "Nutzerbedürfnisse lösen."
    ),
}

ANCHORS = {
    "A": "Product Engineering",
    "B": "AI Integration",
    "C": "Product Thinking",
}

P2_ONLY_TERMS = (
    "manulife",
    "pawhaven",
    "github copilot",
    "millions of investors",
    "millionen von anlegern",
    "3 engineering teams",
    "3 engineering-teams",
    "5 markets",
    "5 märkten",
)

TECH_TERMS = (
    "react", "typescript", "node.js", "nestjs", "javascript",
    "angular", "vue", "mongodb", "express.js", "tailwindcss",
)


def normalize(text: object) -> str:
    return " ".join(str(text or "").split())


def validate_hybrid_p3(data: dict) -> list[str]:
    """Return structural/provenance issues for a hybrid_v1 cover letter."""
    issues: list[str] = []
    lang = normalize(data.get("language")).lower()
    if lang not in FOUNDATION:
        return ["language must be en or de for hybrid P3 validation"]

    if data.get("p3_version") != P3_VERSION:
        issues.append(f"p3_version must be {P3_VERSION!r}")

    p3 = normalize(data.get("contribution"))
    foundation = FOUNDATION[lang]
    if not p3.startswith(foundation):
        issues.append("P3 must begin with the immutable language-specific Foundation sentence")

    dynamic = p3[len(foundation):].strip() if p3.startswith(foundation) else p3
    company = normalize(data.get("company_short") or data.get("company"))
    first_dynamic_sentence = re.split(r"(?<=[.!?])\s+", dynamic, maxsplit=1)[0]
    if not company or company.casefold() not in first_dynamic_sentence.casefold():
        issues.append("the dynamic company-alignment sentence must name the target company")

    words = p3.split()
    minimum, maximum = (60, 85) if lang == "en" else (30, 45)
    if data.get("jd_requires_fluent_german") is True:
        maximum = 75 if lang == "en" else 35
    if not minimum <= len(words) <= maximum:
        issues.append(f"P3 must contain {minimum}-{maximum} words (got {len(words)})")

    # Foundation is one sentence; the dynamic part must provide company interest
    # and a separate contribution sentence.
    terminals = re.findall(r"[.!?](?=\s|$)", dynamic)
    if len(terminals) < 2:
        issues.append("P3 must contain two dynamic sentences: company interest and contribution")

    lowered = p3.casefold()
    repeated = [term for term in P2_ONLY_TERMS if term in lowered]
    if repeated:
        issues.append("P3 repeats fixed P2 evidence: " + ", ".join(repeated))

    tech_hits = [term for term in TECH_TERMS if re.search(rf"(?<![a-z0-9]){re.escape(term)}(?![a-z0-9])", lowered)]
    if len(tech_hits) >= 2:
        issues.append("P3 must not contain a technology-stack list: " + ", ".join(tech_hits))

    review = data.get("p3_review")
    if not isinstance(review, dict):
        issues.append("p3_review metadata is required for hybrid P3")
        return issues

    selected = review.get("selected_anchors")
    if (
        not isinstance(selected, list)
        or not 1 <= len(selected) <= 2
        or any(not isinstance(anchor, str) or anchor not in ANCHORS for anchor in selected)
        or len(set(selected)) != len(selected)
    ):
        issues.append("p3_review.selected_anchors must contain one or two unique values from A, B, C")

    for key, label in (
        ("anchor_rationale", "anchor selection rationale"),
        ("company_evidence", "verifiable company evidence"),
        ("company_source_url", "official company source URL"),
        ("jd_role_evidence", "JD role evidence"),
    ):
        if not normalize(review.get(key)):
            issues.append(f"p3_review.{key} is required ({label})")

    source_url = normalize(review.get("company_source_url"))
    if source_url and not source_url.startswith("https://"):
        issues.append("p3_review.company_source_url must be an https URL")

    return issues
