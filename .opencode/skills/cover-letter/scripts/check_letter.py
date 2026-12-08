#!/usr/bin/env python3
"""Mechanical check for one cover-letter JSON built from the evidence bank.

The letter language always follows the JD language: `language` is `en` or `de`
and must match `jd_language` (`English` / `German`). Everything below is checked
against that language, so an English fixed sentence can never leak into a German
letter or the other way round.

Usage:
    python3 .opencode/skills/cover-letter/scripts/check_letter.py letter.json [--pdf letter.pdf]
"""
from __future__ import annotations

import argparse
import json
import re
from pathlib import Path

import fitz

from alignment import check_alignment, content_tokens, load_jd, term_in
from grammar import check_grammar
from render import (
    BANNED_PHRASES,
    CLOSING,
    DEFAULT_SALUTATION,
    ANGLE_EVIDENCE,
    ANGLE_P2,
    EVIDENCE_BY_LANG,
    EVIDENCE_FULL,
    EVIDENCE_LEAD,
    WORD_LIMITS,
    clean,
    normalize_jd_language,
    normalize_language,
    strip_role_suffix,
)

failures: list[str] = []


def check(ok: bool, label: str, detail: str = "") -> None:
    print(("PASS  " if ok else "FAIL  ") + label + (f" — {detail}" if detail and not ok else ""))
    if not ok:
        failures.append(label)


def tokens(text: str) -> list[str]:
    """Words including umlauts; `[a-z]+` would split German compounds."""
    return re.findall(r"[^\W_]+", text.lower(), re.UNICODE)


STOP = {
    # English
    "the", "a", "an", "and", "to", "of", "in", "my", "with", "for", "at", "on",
    "that", "this", "is", "was", "be", "as", "it", "i", "we", "you", "your", "our",
    # German
    "der", "die", "das", "den", "dem", "des", "und", "zu", "von", "im", "mit", "für",
    "auf", "an", "ist", "war", "als", "es", "ich", "wir", "sie", "ihr", "ihre", "ihren",
    "ein", "eine", "einen", "einem", "einer", "nicht", "auch", "bei", "aus", "sich",
    "über", "vor", "nach", "durch", "wurde", "werden", "hat", "habe", "kann",
}

PAW_LABELS = {
    "en": ("outside work", "personal", "open-source", "own time"),
    "de": ("neben meiner arbeit", "nebenbei", "persönlich", "open-source", "freizeit", "eigenes projekt", "privat"),
}


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("json_path")
    ap.add_argument("--pdf")
    args = ap.parse_args()

    path = Path(args.json_path)
    data = json.loads(path.read_text(encoding="utf-8"))

    required = (
        "company", "company_short", "role", "company_city", "core_tech", "source",
        "company_business_or_product", "relevance_to_my_experience", "contribution", "language", "jd_language",
    )
    missing = [k for k in required if not clean(data.get(k))]
    check(not missing, "required fields present", ", ".join(missing))

    business_words = len(clean(data.get("company_business_or_product")).split())
    check(3 <= business_words <= 8,
          "company_business_or_product is concise (3–8 words)",
          f"{business_words} words")
    relevance_words = len(clean(data.get("relevance_to_my_experience")).split())
    if not 12 <= relevance_words <= 25:
        print(f"WARN  relevance_to_my_experience is outside the 12–25 word guideline ({relevance_words} words); review for concision, but this is not a hard failure")

    # Language: one letter language, derived from the JD, never chosen freely.
    raw_lang = clean(data.get("language"))
    try:
        lang = normalize_language(raw_lang)
        check(True, f"language is valid ({lang})", raw_lang)
    except ValueError:
        lang = "en"
        check(False, "language is valid (en/de)", raw_lang)

    review_copy = bool(data.get("review_copy"))
    raw_jd = clean(data.get("jd_language"))
    jd_lang = normalize_jd_language(raw_jd)
    if jd_lang:
        if review_copy and jd_lang != lang:
            print("SKIP  review copy: letter language differs from the JD on purpose (not for submission)")
        else:
            check(jd_lang == lang, f"letter language matches the JD language ({raw_jd})", f"{lang} vs {raw_jd}")
    else:
        check(raw_jd != "", "jd_language is recorded", raw_jd)
        check(lang == "en", "JD language Other/Unknown falls back to English", raw_jd)

    role = strip_role_suffix(clean(data.get("role")))
    check(bool(role) and "(" not in role, "role has no gender suffix", role)

    angle = clean(data.get("angle"))
    ids = [clean(x) for x in (data.get("evidence_ids") or []) if clean(x)]
    if angle:
        check(angle in ANGLE_P2[lang], "angle is fullstack, frontend or ai", angle)
        if angle in ANGLE_P2[lang]:
            ids = list(ANGLE_EVIDENCE[angle])
            proof_points = list(ANGLE_P2[lang][angle])
        else:
            proof_points = []
    else:
        # legacy files: fixed sentences selected by their evidence ids
        proof_points = [
            EVIDENCE_LEAD[lang][ids[0]],
            EVIDENCE_FULL[lang][ids[1]],
        ] if len(ids) == 2 and all(x in EVIDENCE_LEAD[lang] for x in ids) else []
    check(len(ids) >= 1 and all(x.startswith("M") for x in ids),
          "evidence ids are Manulife ids (PawHaven is fixed)", str(ids))
    evidence = EVIDENCE_BY_LANG[lang]
    unknown = [x for x in ids if x not in evidence]
    check(not unknown, "evidence ids are known", ", ".join(unknown))
    check(len(proof_points) >= 2, "P2 sentences exist for the angle/evidence", str(angle or ids))
    number_words = {
        "en": r"\d|\b(one|two|three|four|five|six|seven|eight|nine|ten)\b",
        "de": r"\d|\b(zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn)\b",
    }[lang]
    numbered = [proof_points[0]]
    if angle == "ai":
        numbered.append(proof_points[1])
    check(all(re.search(number_words, p.lower()) for p in numbered),
          "the factual proof points contain a result", str(numbered))
    check(all(12 <= len(p.split()) <= 35 for p in proof_points),
          "proof points are concise (12–35 words)", str([len(p.split()) for p in proof_points]))
    if lang == "de":
        check(bool(proof_points) and re.match(r"^[a-zäöüß]+ ich\b", proof_points[0]) is not None,
              "P2 first proof continues the lead (verb + ich)", proof_points[0][:60] if proof_points else "")
        check(all(p[:1].isupper() for p in proof_points[1:]),
              "P2 later proofs start a sentence", str([p[:12] for p in proof_points[1:]]))
    else:
        check(bool(proof_points) and proof_points[0].startswith("I "),
              "P2 first proof starts with I", proof_points[0][:60] if proof_points else "")
        check(all(p[:1].isupper() for p in proof_points[1:]),
              "P2 later proofs start a sentence", str([p[:12] for p in proof_points[1:]]))

    opener = "i " if lang == "en" else "ich "
    if (not angle) and len(proof_points) >= 3:
        check(not all(p.lower().startswith(opener) for p in proof_points),
              "proof points vary their opening")

    paw_idx = [i for i, x in enumerate(ids) if x.startswith("P")]
    if paw_idx:
        for i in paw_idx:
            if i < len(proof_points):
                text = proof_points[i].lower()
                check("pawhaven" in text and any(w in text for w in PAW_LABELS[lang]),
                      "PawHaven is labelled as a personal project", proof_points[i])

    jd_req = [clean(x) for x in (data.get("jd_requirements") or []) if clean(x)]
    check(len(jd_req) == 2, "jd_requirements has 2 entries", str(len(jd_req)))

    contribution = clean(data.get("contribution"))
    check(len(contribution.split()) >= 8, "contribution has enough detail", contribution)

    pdf = Path(args.pdf) if args.pdf else path.parent / "Qi_Zhang_Cover_Letter.pdf"
    if not pdf.exists():
        print("SKIP  rendered PDF not found; run render.py first")
        return 1 if failures else 0

    if pdf.stat().st_mtime + 0.5 < path.stat().st_mtime:
        check(False, "PDF is newer than the JSON", "re-render before checking")
    doc = fitz.open(pdf)
    text = re.sub(r"\s+", " ", " ".join(page.get_text() for page in doc))
    low = text.lower()
    check("pawhaven" in low and any(w in low for w in PAW_LABELS[lang]),
          "PawHaven fixed sentence is present and labelled")

    check(doc.page_count == 1, "one page", f"{doc.page_count} pages")

    salutation = clean(data.get("salutation")) or DEFAULT_SALUTATION[lang]
    start = text.find(salutation)
    body = text[start:] if start >= 0 else text
    closing = clean(data.get("closing")) or CLOSING[lang]
    if closing in body:
        body = body[:body.find(closing)]
    words = len(body.split())
    min_words, max_words = WORD_LIMITS[lang]
    check(min_words <= words <= max_words,
          f"word count {words}/{min_words}-{max_words}", f"{words} not in {min_words}-{max_words}")

    grammar_issues = check_grammar(body, lang)
    engine = "de-DE + German rules" if lang == "de" else "en-US + English rules"
    check(not grammar_issues, f"grammar and language ({engine})",
          " | ".join(grammar_issues[:5]))

    if review_copy:
        print("SKIP  JD alignment (review copy — the sendable letter is the JD-language version)")
    else:
        alignment_issues = check_alignment(data, path.parent)
        check(not alignment_issues, "cover letter answers the JD",
              " | ".join(alignment_issues[:4]))

    hits = [p for p in BANNED_PHRASES[lang] if p in low]
    check(not hits, "no banned phrases", ", ".join(hits))

    check(closing in text, f"closing is '{closing}'")

    contact = clean(data.get("contact_name"))
    sal = salutation.lower()
    if lang == "en":
        check(sal.startswith("dear "), "salutation is English", salutation)
        titles = ("mr.", "mrs.", "ms.", "miss", "herr", "frau", "dr.")
        if contact:
            check(contact.lower() in sal and not any(t in sal for t in titles),
                  "salutation uses the full JD name without a gender title", contact)
    else:
        check(sal.startswith("guten tag ") or sal.startswith("sehr geehrte damen und herren"),
              "salutation is German formal", salutation)
        if contact:
            check(contact.lower() in sal, "salutation uses the full JD name", contact)
            check(not any(t in sal for t in ("herr", "frau", "mr.", "ms.")),
                  "salutation has no gender title", salutation)

    first_name = clean(data.get("first_name"))
    if not first_name:
        from render import load_config

        first_name = clean(load_config().get("applicant", {}).get("firstName"))
    if lang == "en":
        check("years of experience in software engineering" in low,
              "P1 states overall software-engineering experience")
        check("full-stack development in my current role" in low,
              "P1 describes current full-stack role without naming the employer")
    else:
        check("jahren erfahrung in der softwareentwicklung" in low,
              "P1 states overall software-engineering experience")
        check("full-stack-entwicklung in meiner aktuellen position" in low,
              "P1 describes current full-stack role without naming the employer")
    for field in ("company_business_or_product", "relevance_to_my_experience"):
        value = clean(data.get(field)).lower()
        check(bool(value) and value in low, f"P1 dynamic field {field} rendered")

    # No fixed sentence from the other language may survive a translation.
    foreign = {
        "en": ("mit freundlichen grüßen", "bewerbung als", "ich bin ", "in den vergangenen fünf jahren",
               "neben meiner arbeit", "sehr geehrte"),
        "de": ("my name is", "kind regards", "i am confident", "during the past five years",
               "outside work", "application as", "dear "),
    }[lang]
    leaks = [p for p in foreign if p in low]
    check(not leaks, "no fixed sentences from the other language", ", ".join(leaks))

    check(not any(p in low for p in ("newegg", "hucai")), "no previous employers mentioned")

    # Repeated five-word phrases indicate template padding. Check the body, not
    # the subject line: a long role repeats there by design.
    toks = tokens(body)
    grams = {}
    for i in range(len(toks) - 4):
        gram = tuple(toks[i:i + 5])
        if sum(1 for w in gram if w not in STOP) < 2:
            continue
        grams[gram] = grams.get(gram, 0) + 1
    dup = [" ".join(g) for g, c in grams.items() if c > 1]
    check(not dup, "no repeated five-word phrases", "; ".join(dup[:3]))

    for eid, proof in zip(ids, proof_points):
        check(proof.lower() in low, f"proof {eid} rendered", proof[:60])
    check(contribution.lower() in low, "contribution rendered")

    # P3 must be about this company, not a generic paragraph that survives a
    # company-name swap. The company name is mandatory, and at least two
    # non-generic content terms must come from this JD.
    company = clean(data.get("company_short")) or clean(data.get("company"))
    contribution_text = clean(data.get("contribution"))
    check(bool(company) and company.lower() in contribution_text.lower(),
          "P3 names the company", company or "(company missing)")

    jd_text = load_jd(data, path.parent) or ""
    jd_terms = content_tokens(jd_text)
    generic_p3 = {
        "react", "typescript", "javascript", "node", "nodejs", "nestjs", "express",
        "redux", "angular", "vue", "html", "css", "frontend", "backend", "fullstack",
        "full", "stack", "microservices", "service", "services", "api", "apis",
        "tests", "testing", "test", "reviews", "review", "deployments", "deployment",
        "docker", "kubernetes", "azure", "cloud", "agile", "scrum", "tools", "tool",
        "ki", "ai", "coding", "agents", "agent", "anforderungen", "implementierung",
        "entwicklung", "qualität", "wartbarkeit", "schnittstellen", "features",
        "product", "produkt", "engineering", "software", "praxis", "ansatz",
        "verantwortung", "auslieferung", "prozesse", "prozess", "systeme", "system",
        "daten", "data", "kunden", "customer", "customers", "team", "teams",
        "bringe", "bringen", "bringt", "setze", "setzen", "setzt", "unterstützen",
        "unterstütze", "unterstützt", "fachliche", "fachlich", "abzugeben", "abgeben",
        "durchgängige", "durchgängig", "saubere", "sauber", "automatisierte",
        "automatisiert", "nachvollziehbar", "trennung", "anforderungen", "aufgaben",
        "verantwortung", "qualität", "wartbarkeit", "auslieferung", "implementierung",
        "entwickle", "entwickeln", "entwickelt", "arbeite", "arbeiten", "arbeitet",
        "baue", "bauen", "baut", "nutze", "nutzen", "nutzt", "kenne", "kennen",
    }
    specific = [
        t for t in content_tokens(contribution_text)
        if len(t) >= 5 and t not in generic_p3 and any(term_in(t, jt) for jt in jd_terms)
    ]
    check(len(specific) >= 2, "P3 uses at least 2 JD-specific terms",
          ", ".join(specific[:8]) or "none")
    check(clean(data.get("source")).lower() in low, "source rendered")

    copied = []
    for eid, proof in zip(ids, proof_points):
        if eid == "M1":
            # M1 is the fixed technical bullet the user explicitly requested;
            # it is intentionally close to the evidence wording.
            continue
        clause = evidence[eid][1]
        cw, pw = tokens(clause), tokens(proof)
        if " ".join(cw) == " ".join(pw):
            copied.append(eid)
            continue
        for i in range(len(cw) - 9):
            if " ".join(cw[i:i + 10]) in " ".join(pw):
                copied.append(eid)
                break
        cset = {w for w in cw if w not in STOP}
        pset = {w for w in pw if w not in STOP}
        overlap = len(cset & pset) / max(1, len(cset | pset))
        if overlap > 0.65:
            copied.append(f"{eid} (overlap {overlap:.2f})")
    if angle:
        print("SKIP  proof points are the fixed angle sentences by design")
    else:
        check(not copied, "proof points are not paraphrased CV bullets", ", ".join(copied))

    check(role.lower() in low, "role rendered")
    city = clean(data.get("company_city")).split(",")[0].strip()
    check(city.lower() in low, "city rendered", city)
    check(not re.search(r"\b(region|area|metropolitan)\b", clean(data.get("company_city")), re.I),
          "company_city is a city, not a region", clean(data.get("company_city")))

    doc.close()
    print()
    if failures:
        print(f"RESULT: {len(failures)} check(s) failed")
        return 1
    print("RESULT: all checks passed")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
