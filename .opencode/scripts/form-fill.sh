#!/bin/zsh
# form-fill.sh — build the profile from job-hunter.config.json and run form-fill.js
#
# Usage:  .opencode/scripts/form-fill.sh <tab-id> [job-folder]
#
#   tab-id      the browse tab id the application form is open in
#   job-folder  optional; when given, that vacancy's cover-letter PDF is added
#               to the profile as cover_letter_file so a cover-letter upload
#               field can be reported with the right path
#
# It prints the JSON report from form-fill.js. It never clicks Submit.
set -u
setopt NULL_GLOB

REPO="$(cd "$(dirname "$0")/../.." && pwd)"
CONFIG="${JOB_HUNTER_CONFIG:-$REPO/job-hunter.config.json}"
TAB="${1:-}"
FOLDER="${2:-}"

if [ -z "$TAB" ]; then
  print -u2 -- "usage: form-fill.sh <tab-id> [job-folder]"
  exit 2
fi
if [ ! -f "$CONFIG" ]; then
  print -u2 -- "form-fill: config not found: $CONFIG"
  exit 2
fi

TMP="$(mktemp "${TMPDIR:-/tmp}/form-fill.XXXXXX.js")"
trap 'rm -f "$TMP"' EXIT

python3 - "$CONFIG" "$REPO/.opencode/scripts/form-fill.js" "$TMP" "$FOLDER" <<'PY'
import json, sys, os, datetime, re

config_path, template_path, out_path, folder = sys.argv[1:5]
cfg = json.load(open(config_path, encoding="utf-8"))
app = cfg.get("applicant") or {}
screening = (cfg.get("applications") or {}).get("screening") or {}

# earliest start = today + noticePeriod
notice = str(screening.get("noticePeriod") or "30 days")
m = re.search(r"(\d+)\s*(day|week|month)", notice, re.I)
start = screening.get("earliestStartDate") or ""
if m:
    n, unit = int(m.group(1)), m.group(2).lower()
    days = n if unit == "day" else n * 7 if unit == "week" else n * 30
    start = (datetime.date.today() + datetime.timedelta(days=days)).isoformat()

profile = {
    "first_name": app.get("firstName", ""),
    "last_name": app.get("lastName", ""),
    "native_first_name": app.get("nativeFirstName", ""),
    "native_last_name": app.get("nativeLastName", ""),
    "email": app.get("email", ""),
    # phone: local number only; the country selector is set separately
    "phone": re.sub(r"^\+?\d{1,3}[\s-]*", "", str(app.get("phone", ""))).replace(" ", ""),
    "street": (screening.get("postalAddress") or {}).get("street", ""),
    "house_number": "1",
    "postal_code": (screening.get("postalAddress") or {}).get("postalCode", ""),
    "city": (screening.get("postalAddress") or {}).get("city", "") or app.get("currentCity", ""),
    "country": (screening.get("postalAddress") or {}).get("country", "") or app.get("countryOfResidence", ""),
    "salary": screening.get("salaryExpectation", ""),
    "phone_device_type": "Mobile",
    "phone_country_code": "China",
    "start_date": start,
    "german_level": screening.get("germanLevel", ""),
    "english_level": screening.get("englishLevel", ""),
    "work_permit": screening.get("workAuthorization", ""),
    "how_did_you_hear": screening.get("howDidYouHear", ""),
    "linkedin": app.get("linkedinUrl", ""),
    "portfolio": app.get("portfolioUrl", ""),
    "date_of_birth": app.get("dateOfBirth", ""),
    "place_of_birth": (screening.get("postalAddress") or {}).get("city", "") or app.get("currentCity", ""),
    "nationality": app.get("nationality", ""),
    "salutation": screening.get("gender", ""),
    "notice_period": notice,
    "visa_sponsorship": "No" if screening.get("requiresSponsorship") is False else (screening.get("requiresSponsorship") or ""),
    "worked_at_company": "No" if screening.get("workedAtCompanyOrRelative") in ("No", False) else (screening.get("workedAtCompanyOrRelative") or ""),
    "resides_in_germany": "Yes" if str(app.get("countryOfResidence", "")).lower() == "germany" else "No",
    "years_experience": re.sub(r"\D", "", str(screening.get("yearsOfExperience", ""))) or "",
    "consent": "Yes",
    "current_employee": "No",
    "us_person": "No" if str(app.get("citizenships", [])) and "united states" not in " ".join(map(str, app.get("citizenships", []))).lower() else "",
    "security_clearance": "No",
}
if folder:
    pdf = os.path.join(folder, "Qi_Zhang_Cover_Letter.pdf")
    if os.path.exists(pdf):
        profile["cover_letter_file"] = pdf
    jd = os.path.join(folder, "jd.txt")
    if os.path.exists(jd):
        profile["jd_file"] = jd

tpl = open(template_path, encoding="utf-8").read()
out = tpl.replace("__PROFILE__", json.dumps(profile, ensure_ascii=False))
open(out_path, "w", encoding="utf-8").write(out)
PY

browse execute --file "$TMP" --tab "$TAB" --timeoutMs=180000
