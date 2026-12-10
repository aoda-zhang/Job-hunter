#!/usr/bin/env python3
"""Grammar gate for cover letters.

Two layers:

1. LanguageTool (de-DE / en-US) — real grammar, punctuation, casing and
   typography. Spelling matches (TYPOS) are ignored because company names and
   tech terms are always flagged; the structural checks in check_letter.py cover
   the vocabulary that matters.
2. Language-specific rules — the error classes LanguageTool does not catch and
   that actually appeared in review. German: wrong verb collocations,
   separable-verb placement, anglicisms and English leftovers. English: subject-
   verb agreement after a singular subject, cover-letter clichés and jargon.

The fixed sentences (P1 shell, P2 lead, P4, subject, salutation, closing, date)
are generated in render.py, so this module only ever sees the rendered letter
body: the fixed Manulife delivery, AI-workflow, open-source project and engineering-principles content, the contribution and the company fields.
"""
from __future__ import annotations

import os
import re
import shutil
import subprocess
from pathlib import Path

# LanguageTool needs a Java runtime. Homebrew's openjdk is not on PATH by
# default; add it here so the checker works without shell setup.
JAVA_DIRS = ("/opt/homebrew/opt/openjdk/bin", "/usr/local/opt/openjdk/bin")

# LanguageTool categories worth failing on. TYPOS is excluded: proper nouns and
# tech terms (Gofore, NestJS, PawHaven, Vercel, deploybaren) are always flagged.
REPORTED_CATEGORIES = {
    "GRAMMAR", "PUNCTUATION", "CASING", "TYPOGRAPHY", "REDUNDANCY", "COMPOUNDS",
}

# High-precision German checks. Each entry is (regex, message). They must not
# fire on correct text; add a rule only for an error class seen in review.
GERMAN_RULES: tuple[tuple[str, str], ...] = (
    (
        r"\bbegleite(?:n|st|t)?\s+(?:diese|die|meine)\s+Arbeit\b",
        "collocation: 'diese Arbeit machen', not 'diese Arbeit begleiten'",
    ),
    (
        r"\b(?:diese|die|meine)\s+Arbeit\b[^.]{0,40}\bbegleite",
        "collocation: 'diese Arbeit machen', not 'diese Arbeit begleiten'",
    ),
    (
        r"\b(?:bringe|bringt|bringen|brachte)\b[^.]{0,80}\bAnsatz\b[^.]{0,20}\bmit\b",
        "collocation: use 'einen Ansatz einbringen', not 'mitbringen'",
    ),
    (
        r"\bVerantwortung\b[^.]{0,40}\bbieten\b",
        "collocation: 'Verantwortung übernehmen', not 'Verantwortung bieten'",
    ),
    (
        r"\bmit,\s+(?:die|der|das|den|dem)\b",
        "separable verb: the 'mit' of 'mitentwickeln' is stranded before the comma; use 'war an der Entwicklung beteiligt'",
    ),
    (
        r"\bProduktion\s+auf\b",
        "use 'Produktivbetrieb' or 'Produktiv-Deployment', not 'Produktion auf'",
    ),
    (
        r"\bin\s+verschiedene\s+Phasen\b",
        "case: 'in verschiedenen Phasen' (dative plural)",
    ),
    (
        r"\bbenötige\s+kein\s+Visa-Sponsoring\b",
        "use 'bin nicht auf ein Visa-Sponsoring angewiesen'",
    ),
    (
        r"\bVielen Dank für Ihre Zeit und Ihre Berücksichtigung\b",
        "use '... und die Berücksichtigung meiner Bewerbung'",
    ),
    (r"\bmein Name ist\b", "banned opening: use 'Ich bin ...'"),
    (r"\bIch bin der Meinung\b", "hedging: state the point directly"),
    (r"\bam Ende des Tages\b", "anglicism: 'letztlich'"),
    (r"\bin der Lage\b", "anglicism: use 'kann'"),
    (r"\bich bin verantwortlich für\b", "anglicism: use 'ich verantworte'"),
    (r"\bSinn machen\b", "colloquial: 'Sinn ergeben'"),
    (r"\bPasst perfekt zu mir\b", "generic phrase"),
)

# High-precision English checks: the clichés and agreement slips LanguageTool
# en-US does not reliably catch.
ENGLISH_RULES: tuple[tuple[str, str], ...] = (
    (r"\b(?:experience|background|work|skill|knowledge)\s+(?:enable|allow|make|help)\b",
     "subject-verb agreement: third-person singular subject needs 'enables/allows/makes/helps'"),
    (r"\bI am writing to (?:apply|express)\b", "cliché opening: start with the fact, not the act of writing"),
    (r"\bI am (?:very )?passionate about\b", "cliché: show the work, not the passion"),
    (r"\bteam[- ]player\b", "cliché"),
    (r"\bhard[- ]working\b", "cliché"),
    (r"\bdetail[- ]oriented\b", "cliché"),
    (r"\bself[- ]starter\b", "cliché"),
    (r"\bgo[- ]getter\b", "cliché"),
    (r"\bthink outside the box\b", "cliché"),
    (r"\bhit the ground running\b", "cliché"),
    (r"\bwear many hats\b", "cliché"),
    (r"\bleverage\b", "jargon: use 'use'"),
    (r"\butilize\b", "jargon: use 'use'"),
    (r"\bsynerg", "jargon"),
    (r"\bcutting[- ]edge\b", "cliché"),
    (r"\bfast[- ]paced\b", "cliché"),
    (r"\bdynamic environment\b", "cliché"),
    (r"\bresults[- ]driven\b", "cliché"),
    (r"\bI would be a (?:great|perfect) fit\b", "generic claim: state the contribution"),
    (r"\bI believe I would\b", "hedging: 'I can'"),
    (r"\bcontributed\s+the\b", "preposition: 'contributed to the'"),
)

# German function words that never belong in an English letter.
GERMAN_LEAK = re.compile(
    r"\b(?:und|der|das|ich|nicht|mit|für|auch|sich|werden|wird|sind|eine|einen|einem)\b",
    re.IGNORECASE,
)

# English words that can never be correct inside a German letter body.
ENGLISH_LEAK = re.compile(
    r"\b(?:the|and|with|your|you|our|is|are|for|of|my)\b",
    re.IGNORECASE,
)
ENGLISH_SENTENCE_START = re.compile(r"(?:^|[.!?]\s+)(?:I|We|My|Our|The|This)\s")


def _java_works(path: str) -> bool:
    """macOS ships a /usr/bin/java stub that exists but fails without a JDK."""
    try:
        result = subprocess.run(
            [path, "-version"], capture_output=True, timeout=15, check=False
        )
        return result.returncode == 0
    except (OSError, subprocess.SubprocessError):
        return False


def _ensure_java() -> str | None:
    found = shutil.which("java")
    if found and _java_works(found):
        return found
    for directory in JAVA_DIRS:
        candidate = Path(directory) / "java"
        if candidate.exists() and _java_works(str(candidate)):
            os.environ["PATH"] = directory + os.pathsep + os.environ.get("PATH", "")
            os.environ.setdefault("JAVA_HOME", str(candidate.parent.parent))
            return str(candidate)
    return None


def _language_tool_matches(text: str, lang: str) -> tuple[list[str], str | None]:
    if not _ensure_java():
        return [], (
            "Java runtime not found; install it with 'brew install openjdk' so the "
            "LanguageTool grammar check can run"
        )
    try:
        import language_tool_python
    except ImportError:
        return [], "language_tool_python not installed; run 'pip install language_tool_python'"

    tool = language_tool_python.LanguageTool("de-DE" if lang == "de" else "en-US")
    try:
        reported = []
        for match in tool.check(text):
            if match.category not in REPORTED_CATEGORIES:
                continue
            snippet = text[match.offset:match.offset + match.error_length]
            suggestion = match.replacements[0] if match.replacements else "—"
            reported.append(f"{match.rule_id}: {snippet!r} -> {suggestion!r}")
        return reported, None
    finally:
        try:
            tool.close()
        except Exception:
            pass


def check_grammar(text: str, lang: str) -> list[str]:
    """Return a list of grammar/style problems; empty means clean."""
    issues: list[str] = []

    lt_issues, setup_error = _language_tool_matches(text, lang)
    if setup_error:
        issues.append(setup_error)
    else:
        issues.extend(lt_issues)

    if lang == "de":
        for pattern, message in GERMAN_RULES:
            match = re.search(pattern, text, re.IGNORECASE)
            if match:
                issues.append(f"{message} — found {match.group(0)!r}")
        leak = ENGLISH_LEAK.search(text)
        if leak:
            issues.append(f"English word in a German letter: {leak.group(0)!r}")
        start = ENGLISH_SENTENCE_START.search(text)
        if start:
            issues.append(f"English sentence start in a German letter: {start.group(0)!r}")
    else:
        for pattern, message in ENGLISH_RULES:
            match = re.search(pattern, text, re.IGNORECASE)
            if match:
                issues.append(f"{message} — found {match.group(0)!r}")
        leak = GERMAN_LEAK.search(text)
        if leak:
            issues.append(f"German word in an English letter: {leak.group(0)!r}")

    return issues
