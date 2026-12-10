#!/usr/bin/env python3
"""Fill the fixed cover-letter template from a small JSON file.

Usage:
    python3 .opencode/skills/cover-letter/scripts/render.py letter.json
    cat letter.json | python3 .opencode/skills/cover-letter/scripts/render.py -

Only the template's variable fields are replaced. All other sentences, wording,
punctuation and paragraph order stay exactly as in the uploaded template.
"""
from __future__ import annotations

import argparse
import datetime as dt
import json
import re
import sys
from pathlib import Path

import fitz

from p3_validation import validate_hybrid_p3

SKILL_DIR = Path(__file__).resolve().parent.parent
REPO_ROOT = SKILL_DIR.parents[2]
FONT_REG = SKILL_DIR / "fonts" / "Roboto-Regular.ttf"
FONT_BOLD = SKILL_DIR / "fonts" / "Roboto-Bold.ttf"

PAGE_W, PAGE_H = 595.276, 841.89  # DIN A4
# DIN 5008 on A4: left 2.5 cm, right 2.0 cm, top 4.5 cm, bottom 2.5 cm
CM = 28.3465
LEFT = 2.5 * CM          # 70.87 pt
RIGHT = PAGE_W - 2.0 * CM  # 538.58 pt
WIDTH = RIGHT - LEFT
TOP = 4.5 * CM           # 127.56 pt (first main-text line)
BOTTOM = PAGE_H - 2.0 * CM  # 785.20 pt (DIN 5008 Form B bottom margin)

BODY_SIZE = 11.0
LINE_H = 13.2  # 1.2 line spacing
LINEH_FACTOR = 1.2
PARA_GAP = 12.0
FIRST_BASELINE_OFFSET = 11.57
GRAY = (0.102, 0.106, 0.122)

SUBJECT_Y = 280.0
SALUTATION_Y = 310.0
BODY_Y = 338.0
COMPANY_Y = 190.0
STREET_Y = 204.0
CITY_Y = 218.0
DATE_Y = 250.0
SENDER_Y = 127.6
CLOSING_GAP = 12.0
SIGNATURE_GAP = 32.0
ENCLOSURES_GAP = 13.9
LINE_BOX = 14.5  # text line box from baseline area, used for margin math

# P2 is immutable across all applications. Only the language-specific version changes.
# It is never selected, rewritten, scored, or mapped against an individual JD.
PAWHAVEN_URL = "https://github.com/aoda-zhang/PawHaven-FullStack-React-NodeJS"

P2_FIXED = {
    "en": (
        "Over the past five years, I have contributed to the end-to-end delivery of core investment "
        "transaction capabilities, designing and developing reusable modules across "
        "React frontends and Node.js backends for a platform serving millions of investors "
        "and advisers across 5 markets. I also built a multi-agent AI engineering workflow "
        "powered by GitHub Copilot, integrating AI into the software development lifecycle "
        "from requirements analysis to feature delivery. The workflow was subsequently "
        "adopted by 3 engineering teams. Outside of work, I independently designed and "
        "built PawHaven, an open-source animal rescue platform, applying end-to-end design "
        "and AI-assisted full-stack development. It reinforced my belief in software "
        "engineering beyond coding: problem-solving, systems thinking, and continuous "
        "improvement. You can explore the project on GitHub: " + PAWHAVEN_URL
    ),
    "de": (
        "In den vergangenen fünf Jahren habe ich zur End-to-End-Bereitstellung zentraler Investment-"
        "Transaktionsfunktionen beigetragen und wiederverwendbare Module für React-"
        "Frontends und Node.js-Backends einer Plattform entwickelt, die Millionen von "
        "Anlegern und Beratern in 5 Märkten bedient. Außerdem habe ich einen Multi-Agenten-"
        "Workflow für KI-gestütztes Engineering mit GitHub Copilot aufgebaut, der KI in "
        "den Softwareentwicklungszyklus integriert – von der Anforderungsanalyse bis zur "
        "Bereitstellung von Features. Der Workflow wurde anschließend von 3 Engineering-"
        "Teams übernommen. Neben meiner Arbeit habe ich PawHaven, eine Open-Source-"
        "Tierschutzplattform, eigenständig konzipiert und entwickelt und dabei End-to-End-"
        "Design sowie KI-gestützte Full-Stack-Entwicklung umgesetzt. Diese Erfahrung hat "
        "meine Überzeugung bestärkt, dass Softwareentwicklung über das Programmieren "
        "hinausgeht und Problemlösung, systemisches Denken und kontinuierliche "
        "Verbesserung umfasst. Das Projekt finden Sie auf GitHub: " + PAWHAVEN_URL
    ),
}

# The letter language always follows the JD language. Each template is the
# same four-paragraph structure in that language; only the dynamic fields change.
P1 = {
    "en": (
        "I came across the {role} opening at {company_short} on {source}. "
        "I currently work as a Senior Software Engineer with over 9 years of experience, "
        "specializing in full-stack development with React, TypeScript, and Node.js. "
        "I value maintainable architecture and thoughtful engineering decisions that improve "
        "product quality and user experience."
    ),
    "de": (
        "Ich bin auf die Stelle als {role} bei {company_short} auf {source} aufmerksam geworden. "
        "Derzeit arbeite ich als Senior Software Engineer mit über 9 Jahren Berufserfahrung "
        "und spezialisiere mich auf Full-Stack-Entwicklung mit React, TypeScript und Node.js. "
        "Ich lege Wert auf wartbare Architekturen und durchdachte "
        "technische Entscheidungen, die Produktqualität und Nutzererfahrung verbessern."
    ),
}
P4 = {
    "en": (
        "I have a valid work permit for Germany and do not require visa sponsorship. "
        "{german_level_sentence} "
        "My notice period is 30 days, and I am willing to relocate to {relocation_city}. "
        "Thank you for considering my application. "
        "I would be happy to discuss how I can contribute to your engineering team."
    ),
    "de": (
        "Ich verfüge über eine gültige Arbeitserlaubnis für Deutschland und benötige "
        "kein Visum-Sponsoring. {german_level_sentence} "
        "Meine Kündigungsfrist beträgt 30 Tage, und ich bin bereit, nach {relocation_city} "
        "umzuziehen. Vielen Dank für die Berücksichtigung meiner Bewerbung. "
        "Ich freue mich darauf, mit Ihnen zu besprechen, wie ich Ihr Engineering-Team "
        "unterstützen kann."
    ),
}
GERMAN_LEVEL_SENTENCE = {
    "en": "My German is currently at A2 level, and I am actively improving it.",
    "de": "Meine Deutschkenntnisse liegen derzeit auf A2-Niveau, und ich verbessere sie aktiv.",
}
SUBJECT = {
    "en": "Application as {role}",
    "de": "Bewerbung als {role}",
}
DEFAULT_SALUTATION = {
    "en": "Dear Hiring Manager,",
    "de": "Sehr geehrte Damen und Herren,",
}
CLOSING = {
    "en": "Kind regards",
    "de": "Mit freundlichen Grüßen",
}
MONTHS_DE = (
    "Januar", "Februar", "März", "April", "Mai", "Juni",
    "Juli", "August", "September", "Oktober", "November", "Dezember",
)
LANG_ALIASES = {
    "en": "en", "english": "en",
    "de": "de", "german": "de", "deutsch": "de",
}

REQUIRED_FIELDS = (
    "company", "role", "language", "company_city", "core_tech", "source",
    "contribution",
)
BANNED_PHRASES = {
    "en": (
        "years old", "with great interest", "immediately drawn", "take care of your",
        "sustainable success of your", "onboard remotely",
        "you write that", "before that i was",
        "what i want", "i want to do next", "next step in my career", "the kind of work i want",
        "i think i would", "i think i am a good fit", "i believe i would", "i would be a good fit",
    ),
    "de": (
        "hiermit bewerbe ich mich", "hiermit möchte ich mich bewerben", "mein name ist",
        "mit großem interesse", "teamfähig", "belastbar", "flexibel", "teamplayer",
        "ich denke, ich", "ich bin der meinung", "passt perfekt zu mir",
        "was ich als nächstes machen möchte", "der nächste schritt in meiner karriere",
    ),
}

# {tech_points} is only ever a list of named technologies (language, framework,
# library, runtime, database, cloud service). Categories and work areas are not
# technologies and must never be listed there.
NON_TECH_TERMS = (
    "component libraries", "component library", "libraries", "library",
    "frameworks", "framework", "technologies", "technology", "tech stack",
    "tooling", "tools", "frontend", "front-end", "backend", "back-end",
    "fullstack", "full-stack", "web development", "software development",
    "design system", "design systems", "ui", "ux",
)
# Word bands are content guidelines; the real limit is the page geometry below,
# which the renderer enforces before drawing.
WORD_LIMITS = {"en": (200, 306), "de": (220, 350)}

DEFAULTS = {}


def normalize_language(value) -> str:
    """Accept 'en'/'de' or 'English'/'German'/'Deutsch'; anything else fails."""
    lang = LANG_ALIASES.get(clean(value).lower())
    if not lang:
        raise ValueError(f"language must be 'en' or 'de' (got {value!r})")
    return lang


def normalize_jd_language(value) -> str | None:
    """Map a report `JD language` value to 'en'/'de'; Other/Unknown give None."""
    raw = clean(value).lower()
    if raw in LANG_ALIASES:
        return LANG_ALIASES[raw]
    return None


def format_date(day: dt.date, lang: str) -> str:
    if lang == "de":
        return f"{day.day}. {MONTHS_DE[day.month - 1]} {day.year}"
    return f"{day.day} {day.strftime('%B %Y')}"

# Personal facts live in a local, Git-ignored file so the tracked skill stays
# generic. Create cover-letter-personal.json at the repo root.
def load_personal() -> dict:
    path = REPO_ROOT / "cover-letter-personal.json"
    if not path.exists():
        return {}
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except Exception:
        return {}



def load_config() -> dict:
    path = REPO_ROOT / "job-hunter.config.json"
    if not path.exists():
        return {}
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except Exception:
        return {}


def slug(value: str) -> str:
    value = value.lower().strip()
    value = re.sub(r"[^a-z0-9]+", "-", value)
    return value.strip("-") or "company"


def clean(value) -> str:
    return " ".join(str(value or "").split())

# The marker can sit anywhere in a published title:
# "Full-Stack Entwickler (m/w/d) – Fokus Frontend" must lose the marker too.
ROLE_SUFFIX_RE = re.compile(
    r"\s*\((?:all\s*genders?|m\s*/\s*f\s*/\s*d|w\s*/\s*m\s*/\s*d|f\s*/\s*m\s*/\s*d|f\s*/\s*m\s*/\s*x|"
    r"d\s*/\s*f\s*/\s*m|m\s*/\s*w\s*/\s*d|m\s*/\s*f\s*/\s*x|w\s*/\s*m\s*/\s*x|gn)\)",
    re.IGNORECASE,
)


def strip_role_suffix(role: str) -> str:
    previous = None
    while previous != role:
        previous = role
        role = ROLE_SUFFIX_RE.sub("", role)
        role = re.sub(r"\s{2,}", " ", role).strip()
    return role


def wrap(text: str, font: fitz.Font, size: float, width: float) -> list[str]:
    words = text.split()
    lines: list[str] = []
    current = ""
    for word in words:
        trial = word if not current else f"{current} {word}"
        if font.text_length(trial, fontsize=size) <= width:
            current = trial
        else:
            if current:
                lines.append(current)
            current = word
    if current:
        lines.append(current)
    return lines or [""]


class Letter:
    def __init__(self, data: dict, config: dict):
        applicant = config.get("applicant", {})
        fields = dict(DEFAULTS)
        fields.update(load_personal())
        fields.update({k: v for k, v in data.items() if v is not None})
        fields.setdefault("first_name", applicant.get("firstName", ""))
        fields.setdefault("last_name", applicant.get("lastName", ""))
        fields.setdefault("email", applicant.get("email", ""))
        fields.setdefault("phone", applicant.get("phone", ""))
        fields.setdefault("linkedin", applicant.get("linkedinUrl", ""))
        fields.setdefault("sender_city", applicant.get("currentCity", ""))
        fields.setdefault("place", applicant.get("currentCity", "").split(",")[0].strip())
        fields["company"] = clean(fields.get("company"))
        self.lang = normalize_language(fields.get("language"))
        jd_lang = normalize_jd_language(fields.get("jd_language"))
        review_copy = bool(fields.get("review_copy"))
        if jd_lang and jd_lang != self.lang and not review_copy:
            raise ValueError(
                f"letter language {self.lang!r} does not match the JD language {jd_lang!r}; "
                "the cover letter must be written in the JD language"
            )
        if review_copy and jd_lang and jd_lang != self.lang:
            print(
                f"WARNING: review copy only — letter language {self.lang!r} differs from the "
                f"JD language {jd_lang!r}; never submit this file",
                file=sys.stderr,
            )
        today = dt.date.today()
        fields.setdefault("date", format_date(today, self.lang))
        fields.setdefault("closing", CLOSING[self.lang])
        fields.setdefault("salutation", DEFAULT_SALUTATION[self.lang])
        fields.setdefault("relocation_city", (clean(fields.get("company_city")).split(",")[0] or "").strip())
        # Mention A2 only when the JD explicitly requires fluent German.
        requires_fluent_german = fields.get("jd_requires_fluent_german") is True
        fields["german_level_sentence"] = (
            GERMAN_LEVEL_SENTENCE[self.lang] if requires_fluent_german else ""
        )
        fields["role"] = strip_role_suffix(clean(fields.get("role")))
        if not fields["company"] or not fields["role"]:
            raise ValueError("company and role are required")
        missing = [k for k in REQUIRED_FIELDS if not clean(fields.get(k))]
        if missing:
            raise ValueError("missing template fields: " + ", ".join(missing))
        p3_issues = validate_hybrid_p3(fields)
        if p3_issues:
            raise ValueError("invalid hybrid P3: " + "; ".join(p3_issues))
        self.f = {k: clean(v) for k, v in fields.items()}
        self.f["role_article"] = "an" if self.f["role"][:1].lower() in "aeiou" else "a"
        tech = self.f.get("tech_points", "").lower()
        for term in NON_TECH_TERMS:
            if re.search(rf"(?<![a-z0-9]){re.escape(term)}(?![a-z0-9])", tech):
                raise ValueError(
                    "tech_points must list named technologies only "
                    f"(language, framework, library, runtime, database, cloud service); "
                    f"{term!r} is a category, not a technology: {self.f['tech_points']!r}"
                )
        self.reg = fitz.Font(fontfile=str(FONT_REG))
        self.bold = fitz.Font(fontfile=str(FONT_BOLD))
        self.fill_header = bool(data.get("fill_header", True))
        self.highlight_fields = list(data.get("highlight_fields", []))
        self.doc = fitz.open()
        self.page = None
        self.page_no = 0
        self.y = BODY_Y

        # One generic file name for every letter:
        # <First>_<Last>_Cover_Letter.pdf, next to the JSON. A JD that dictates
        # a file name overrides it through "filename".
        base_name = f"{fields['first_name']}_{fields['last_name']}_Cover_Letter"
        name = data.get("filename") or re.sub(r"[^A-Za-z0-9]+", "_", base_name).strip("_")
        out_dir = Path(data.get("__input_dir") or Path.cwd())
        default = out_dir / f"{name}.pdf"
        self.output = Path(data.get("output") or default).expanduser()
        if not self.output.is_absolute():
            self.output = REPO_ROOT / self.output

    def new_page(self, first: bool = False) -> None:
        self.page = self.doc.new_page(width=PAGE_W, height=PAGE_H)
        self.page_no += 1
        self.y = TOP
        if not first:
            header = (
                f"{self.f['first_name']} {self.f['last_name']} · "
                + SUBJECT[self.lang].format(role=self.f["role"])
            )
            self.text((LEFT, self.y + 12), header, self.reg, 8.5, (0.45, 0.45, 0.45))
            self.page.draw_line(
                fitz.Point(LEFT, self.y + 18),
                fitz.Point(RIGHT, self.y + 18),
                color=(0.82, 0.82, 0.82),
                width=0.6,
            )
            self.y += 34

    def text(self, point, text: str, font: fitz.Font, size: float, color=(0, 0, 0)) -> None:
        self.page.insert_text(
            fitz.Point(point[0], point[1]),
            text,
            fontname="cl-" + ("bold" if font is self.bold else "regular"),
            fontfile=str(FONT_BOLD if font is self.bold else FONT_REG),
            fontsize=size,
            color=color,
        )

    def right_text(self, y: float, text: str, font: fitz.Font, size: float, color=(0, 0, 0)) -> None:
        self.text((RIGHT - font.text_length(text, fontsize=size), y), text, font, size, color)

    def justified(self, line: str, y: float) -> None:
        words = line.split()
        if not words:
            return
        if len(words) == 1:
            self.text((LEFT, y), line, self.reg, BODY_SIZE)
            return
        space = self.reg.text_length(" ", fontsize=BODY_SIZE)
        widths = [self.reg.text_length(w, fontsize=BODY_SIZE) for w in words]
        natural = sum(widths) + space * (len(words) - 1)
        extra = max(0.0, (WIDTH - natural) / (len(words) - 1))
        x = LEFT
        for word, word_width in zip(words, widths):
            self.text((x, y), word, self.reg, BODY_SIZE)
            x += word_width + space + extra

    def paragraph(self, text: str, first: bool = False) -> None:
        lines = wrap(text, self.reg, BODY_SIZE, WIDTH)
        if self.page is None:
            self.new_page(first=first)
        for index, line in enumerate(lines):
            if self.y + LINE_H > BOTTOM:
                self.new_page()
            self.text((LEFT, self.y), line, self.reg, BODY_SIZE)
            self.y += LINE_H

    def render(self) -> Path:
        self.new_page(first=True)

        # Recipient block and date. The uploaded template does not highlight
        # these lines, but they are placeholders; fill_header: false keeps them
        # literally as Company / Street / City / Place, dd.mm.2021.
        if self.fill_header:
            # Sender block, top right (DIN 5008)
            sender_lines = [
                f"{self.f['first_name']} {self.f['last_name']}",
                self.f.get("sender_address") or self.f.get("sender_city") or self.f.get("place", ""),
                self.f.get("email", ""),
                self.f.get("phone", ""),
            ]
            if self.f.get("linkedin"):
                sender_lines.append(self.f["linkedin"])
            sender_lines = [line for line in sender_lines if line]
            sy = SENDER_Y
            for idx, line in enumerate(sender_lines[:5]):
                font = self.bold if idx == 0 else self.reg
                self.right_text(sy, line, font, 9.5, GRAY)
                sy += 12.5

            # Recipient block, left (DIN 5008)
            self.text((LEFT, COMPANY_Y), self.f["company"], self.bold, BODY_SIZE)
            if self.f.get("company_street"):
                self.text((LEFT, STREET_Y), self.f["company_street"], self.reg, BODY_SIZE)
            if self.f.get("company_city"):
                self.text((LEFT, CITY_Y), self.f["company_city"], self.reg, BODY_SIZE)
            date_text = f"{self.f['place']}, {self.f['date']}" if self.f.get("place") else self.f["date"]
            self.right_text(DATE_Y, date_text, self.reg, BODY_SIZE)
        else:
            self.text((LEFT, COMPANY_Y), "Company", self.bold, BODY_SIZE)
            self.text((LEFT, STREET_Y), "Street", self.reg, BODY_SIZE)
            self.text((LEFT, CITY_Y), "City", self.reg, BODY_SIZE)
            self.right_text(DATE_Y, "Place, dd.mm.2021", self.reg, BODY_SIZE)

        # Subject line: bold, no "Betreff", no final period (DIN 5008)
        self.text((LEFT, SUBJECT_Y), SUBJECT[self.lang].format(role=self.f["role"]), self.bold, BODY_SIZE)
        salutation = self.f.get("salutation") or DEFAULT_SALUTATION[self.lang]
        self.text((LEFT, SALUTATION_Y), salutation, self.reg, BODY_SIZE)

        # Fixed template body; only the placeholder fields change.
        self.y = BODY_Y
        # P2 is inserted verbatim from the language-specific fixed template.
        p2 = P2_FIXED[self.lang]
        p3 = self.f["contribution"]
        body_texts = [
            P1[self.lang].format(**self.f),
            p2,
            p3,
            clean(P4[self.lang].format(**self.f)),
        ]
        total_lines = sum(len(wrap(t, self.reg, BODY_SIZE, WIDTH)) for t in body_texts)
        end_y = (
            BODY_Y
            + total_lines * LINE_H
            + 3 * PARA_GAP
            + CLOSING_GAP
            + SIGNATURE_GAP
            + LINE_BOX
        )
        if end_y > BOTTOM:
            raise ValueError(
                f"letter needs {end_y - BOTTOM:.0f} pt more room than the DIN 5008 bottom margin allows; "
                "shorten P1, P2 or P3"
            )
        for text in body_texts:
            self.paragraph(text)
            self.y += PARA_GAP
        body = " ".join(body_texts)
        low = body.lower()
        for phrase in BANNED_PHRASES[self.lang]:
            if phrase in low:
                raise ValueError(f"banned phrase in letter: {phrase!r}")
        words = len(body.split())
        min_words, max_words = WORD_LIMITS[self.lang]
        if not min_words <= words <= max_words:
            raise ValueError(
                f"body has {words} words; expected {min_words}-{max_words} for language {self.lang!r}"
            )

        # Closing and signature
        self.y += CLOSING_GAP
        self.text((LEFT, self.y), self.f.get("closing") or CLOSING[self.lang], self.reg, BODY_SIZE, GRAY)

        sig_path = None
        if self.f.get("signature"):
            candidate = Path(self.f["signature"]).expanduser()
            if not candidate.is_absolute():
                candidate = REPO_ROOT / candidate
            if not candidate.exists():
                raise ValueError(f"signature image not found: {candidate}")
            sig_path = candidate

        name_y = self.y + SIGNATURE_GAP
        if sig_path is not None:
            pix = fitz.Pixmap(str(sig_path))
            width_pt = 72.0
            height_pt = width_pt * pix.height / pix.width
            top = self.y + 3 + (SIGNATURE_GAP - 13 - height_pt) / 2
            rect = fitz.Rect(LEFT, top, LEFT + width_pt, top + height_pt)
            self.page.insert_image(rect, filename=str(sig_path), keep_proportion=True)
            name_y = self.y + SIGNATURE_GAP

        signature = f"{self.f['first_name']} {self.f['last_name']}" if self.fill_header else "Firstname Lastname"
        self.text((LEFT, name_y), signature, self.bold, BODY_SIZE, GRAY)

        # Optional yellow highlight for the base template. The final letter has none.
        for field in self.highlight_fields:
            value = self.f.get(field, "")
            if not value:
                continue
            for page in self.doc:
                for rect in page.search_for(value):
                    page.draw_rect(rect + (-1, -2, 1, 2), color=None, fill=(1, 1, 0), overlay=False)

        # Re-add clickable contact data when it appears in the fixed template header.
        for page in self.doc:
            for needle, uri in [
                (self.f.get("email", ""), f"mailto:{self.f.get('email', '')}"),
                (self.f.get("linkedin", ""), self.f.get("linkedin", "")),
                ("PawHaven", PAWHAVEN_URL),
                (PAWHAVEN_URL, PAWHAVEN_URL),
            ]:
                if not needle or not uri:
                    continue
                for rect in page.search_for(needle):
                    page.insert_link({"kind": fitz.LINK_URI, "from": rect, "uri": uri})

        if self.doc.page_count != 1:
            raise ValueError(f"cover letter is {self.doc.page_count} pages; expected 1")
        self.output.parent.mkdir(parents=True, exist_ok=True)
        try:
            self.doc.subset_fonts()
        except Exception:
            pass
        self.doc.save(self.output, garbage=4, deflate=True)
        self.doc.close()
        return self.output


def main() -> int:
    parser = argparse.ArgumentParser(description="Fill the fixed cover-letter template from JSON.")
    parser.add_argument("json_path", help="Path to the letter JSON file, or - for stdin")
    args = parser.parse_args()
    if args.json_path == "-":
        payload = json.load(sys.stdin)
        stem = ""
    else:
        path = Path(args.json_path)
        payload = json.loads(path.read_text(encoding="utf-8"))
        stem = path.stem
        payload.setdefault("__input_dir", str(path.resolve().parent))
    payload.setdefault("__input_stem", stem)
    output = Letter(payload, load_config()).render()
    print(output)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
