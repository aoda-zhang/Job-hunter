#!/usr/bin/env python3
"""Build the deterministic form-fill profile from explicit Job Hunter config."""

from __future__ import annotations

import datetime as dt
import json
import os
import re
import sys
from typing import Any


def _full_date(value: Any, today: dt.date) -> str:
    if not isinstance(value, str) or not re.fullmatch(r"\d{4}-\d{2}-\d{2}", value.strip()):
        return ""
    value = value.strip()
    try:
        parsed = dt.date.fromisoformat(value)
    except ValueError:
        return ""
    return value if parsed >= today else ""


def _start_date(screening: dict[str, Any], applicant: dict[str, Any], today: dt.date) -> str:
    notice = str(screening.get("noticePeriod") or "").strip()
    match = re.fullmatch(r"(\d+)\s*(days?|weeks?|months?)", notice, re.I)
    if match:
        amount = int(match.group(1))
        unit = match.group(2).lower()
        days = amount if unit.startswith("day") else amount * 7 if unit.startswith("week") else amount * 30
        return (today + dt.timedelta(days=days)).isoformat()

    for candidate in (screening.get("earliestStartDate"), applicant.get("availableInGermanyFrom")):
        valid = _full_date(candidate, today)
        if valid:
            return valid
    return ""


def _configured_answer(value: Any) -> str:
    """Convert configured booleans to form labels without inventing defaults."""
    if isinstance(value, bool):
        return "Yes" if value else "No"
    if value is None:
        return ""
    return str(value).strip()


def build_profile(
    cfg: dict[str, Any],
    folder: str = "",
    today: dt.date | None = None,
) -> dict[str, str]:
    today = today or dt.date.today()
    app = cfg.get("applicant") or {}
    screening = ((cfg.get("applications") or {}).get("screening") or {})
    address = screening.get("postalAddress") or {}
    notice = str(screening.get("noticePeriod") or "").strip()

    residence = str(app.get("countryOfResidence") or "").strip()
    profile = {
        "first_name": app.get("firstName", "") or "",
        "last_name": app.get("lastName", "") or "",
        "native_first_name": app.get("nativeFirstName", "") or "",
        "native_last_name": app.get("nativeLastName", "") or "",
        "email": app.get("email", "") or "",
        # Phone number remains local-only; country selection is a separate control.
        "phone": re.sub(r"^\+?\d{1,3}[\s-]*", "", str(app.get("phone", ""))).replace(" ", ""),
        "street": address.get("street", "") or "",
        "house_number": address.get("houseNumber", "") or "",
        "postal_code": address.get("postalCode", "") or "",
        "city": address.get("city", "") or app.get("currentCity", "") or "",
        "country": address.get("country", "") or residence,
        "salary": screening.get("salaryExpectation", "") or "",
        "phone_device_type": app.get("phoneDeviceType", "") or "",
        # Phone country-code handling is tracked separately under JH-020.
        "phone_country_code": "China",
        "start_date": _start_date(screening, app, today),
        "german_level": screening.get("germanLevel", "") or "",
        "english_level": screening.get("englishLevel", "") or "",
        "work_permit": screening.get("workAuthorization", "") or "",
        "how_did_you_hear": screening.get("howDidYouHear", "") or "",
        "linkedin": app.get("linkedinUrl", "") or "",
        "portfolio": app.get("portfolioUrl", "") or "",
        "date_of_birth": app.get("dateOfBirth", "") or "",
        "place_of_birth": app.get("placeOfBirth", "") or "",
        "nationality": app.get("nationality", "") or "",
        "salutation": screening.get("gender", "") or "",
        "notice_period": notice,
        "visa_sponsorship": "No" if screening.get("requiresSponsorship") is False else _configured_answer(screening.get("requiresSponsorship")),
        "worked_at_company": "No" if screening.get("workedAtCompanyOrRelative") in ("No", False) else _configured_answer(screening.get("workedAtCompanyOrRelative")),
        "resides_in_germany": ("Yes" if residence.lower() == "germany" else "No") if residence else "",
        "years_experience": re.sub(r"\D", "", str(screening.get("yearsOfExperience", ""))) or "",
        "consent": _configured_answer(screening.get("consent")),
        "current_employee": _configured_answer(screening.get("currentEmployee")),
        "us_person": _configured_answer(screening.get("usPerson")),
        "security_clearance": _configured_answer(screening.get("securityClearance")),
    }

    if folder:
        pdf = os.path.join(folder, "Qi_Zhang_Cover_Letter.pdf")
        if os.path.exists(pdf):
            profile["cover_letter_file"] = pdf
        jd = os.path.join(folder, "jd.txt")
        if os.path.exists(jd):
            profile["jd_file"] = jd
    return profile


def main(argv: list[str]) -> int:
    if len(argv) != 5:
        print("usage: build_form_profile.py <config> <template> <output> <job-folder>", file=sys.stderr)
        return 2
    config_path, template_path, output_path, folder = argv[1:]
    with open(config_path, encoding="utf-8") as handle:
        cfg = json.load(handle)
    with open(template_path, encoding="utf-8") as handle:
        template = handle.read()
    profile = build_profile(cfg, folder)
    with open(output_path, "w", encoding="utf-8") as handle:
        handle.write(template.replace("__PROFILE__", json.dumps(profile, ensure_ascii=False)))
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
