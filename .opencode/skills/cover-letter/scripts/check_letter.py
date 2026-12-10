#!/usr/bin/env python3
"""Mechanical check for a cover letter with immutable P2 and JD-specific P1/P3 content.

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

from alignment import check_alignment
from grammar import check_grammar
from render import (
    BANNED_PHRASES,
    CLOSING,
    DEFAULT_SALUTATION,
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


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("json_path")
    ap.add_argument("--pdf")
    args = ap.parse_args()

    path = Path(args.json_path)
    data = json.loads(path.read_text(encoding="utf-8"))

    required = (
        "company", "company_short", "role", "company_city", "core_tech", "source", "job_channel",
        "job_responsibility", "company_business_or_product", "contribution", "language", "jd_language",
    )
    missing = [k for k in required if not clean(data.get(k))]
    check(not missing, "required fields present", ", ".join(missing))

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

    # P4 is a fixed practical paragraph. Only the explicit JD flag may add A2 German.
    requires_fluent_german = data.get("jd_requires_fluent_german") is True
    if lang == "en":
        p4_required = (
            "valid work permit for germany",
            "do not require visa sponsorship",
            "notice period is 30 days",
            "willing to relocate to ",
            "thank you for considering my application",
            "i would be happy to discuss how i can contribute to your engineering team",
        )
        p4_forbidden = ("working language", "whatsapp")
        p4_german = "my german is currently at a2 level, and i am actively improving it"
    else:
        p4_required = (
            "gültige arbeitserlaubnis für deutschland",
            "benötige kein visum-sponsoring",
            "kündigungsfrist beträgt 30 tage",
            "bereit, nach ",
            "vielen dank für die berücksichtigung meiner bewerbung",
            "ich freue mich darauf, mit ihnen zu besprechen, wie ich ihr engineering-team unterstützen kann",
        )
        p4_forbidden = ("arbeitssprache", "whatsapp")
        p4_german = "deutschkenntnisse liegen derzeit auf a2-niveau"
    p4_checks = [phrase in low for phrase in p4_required]
    check(all(p4_checks), "P4 contains the fixed practical details and closing",
          ", ".join(phrase for phrase, ok in zip(p4_required, p4_checks) if not ok))
    forbidden_hits = [phrase for phrase in p4_forbidden if phrase in low]
    check(not forbidden_hits, "P4 omits English proficiency and WhatsApp while retaining dynamic relocation destination",
          ", ".join(forbidden_hits))
    check((p4_german in low) == requires_fluent_german,
          "P4 mentions A2 German only when the JD explicitly requires fluent German",
          f"jd_requires_fluent_german={requires_fluent_german}")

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
    job_responsibility = clean(data.get("job_responsibility")).lower()
    company_business = clean(data.get("company_business_or_product")).lower()
    if lang == "en":
        p1_start = text.find("I came across the position")
        p1_end = text.find("Over the past five years", p1_start)
        p1 = text[p1_start:p1_end].lower() if p1_start >= 0 and p1_end > p1_start else ""
        check("i came across the position on" in p1,
              "P1 opens with the position and job channel")
        check("as a senior software engineer with 9 years of experience in full-stack development" in p1,
              "P1 states the approved professional positioning")
        check("like to take care of your" in p1 and "contribute to the sustainable success of your" in p1,
              "P1 uses the approved responsibility and company-context structure")
    else:
        p1_start = text.find("Ich bin über")
        p1_end = text.find("In den vergangenen fünf Jahren", p1_start)
        p1 = text[p1_start:p1_end].lower() if p1_start >= 0 and p1_end > p1_start else ""
        check("ich bin über" in p1 and "auf die stelle aufmerksam geworden" in p1,
              "P1 opens with the position and job channel")
        check("als senior software engineer mit 9 jahren erfahrung in der full-stack-entwicklung" in p1,
              "P1 states the approved professional positioning")
        check("möchte ich mich um ihre" in p1 and "zum nachhaltigen erfolg ihrer" in p1,
              "P1 uses the approved responsibility and company-context structure")
    allowed_responsibilities = (
        {"end-to-end delivery", "restful backend servers", "frontend applications"}
        if lang == "en"
        else {"end-to-end-bereitstellung", "restful-backend-server", "frontend-anwendungen"}
    )
    check(job_responsibility in allowed_responsibilities,
          "P1 responsibility uses one of the three approved language-specific phrases")
    check(bool(p1) and bool(job_channel := clean(data.get("job_channel")).lower()) and job_channel in p1,
          "P1 job channel matches the input field")
    check(bool(p1) and bool(job_responsibility) and job_responsibility in p1,
          "P1 responsibility matches the classified JD responsibility")
    check(bool(p1) and bool(company_business) and company_business in p1,
          "P1 company context matches the researched business or product")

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
