import datetime as dt
import unittest

from build_form_profile import build_profile


TODAY = dt.date(2026, 12, 12)


class BuildFormProfileTests(unittest.TestCase):
    def test_missing_candidate_facts_remain_blank(self):
        profile = build_profile({"applicant": {}, "applications": {"screening": {}}}, today=TODAY)
        for key in (
            "house_number",
            "place_of_birth",
            "phone_device_type",
            "current_employee",
            "us_person",
            "security_clearance",
            "consent",
            "resides_in_germany",
            "notice_period",
            "start_date",
        ):
            with self.subTest(key=key):
                self.assertEqual(profile[key], "")

    def test_explicit_candidate_facts_are_copied(self):
        cfg = {
            "applicant": {
                "placeOfBirth": "Chengdu",
                "phoneDeviceType": "Mobile",
                "countryOfResidence": "Germany",
            },
            "applications": {
                "screening": {
                    "postalAddress": {"houseNumber": "18A"},
                    "currentEmployee": False,
                    "usPerson": False,
                    "securityClearance": True,
                    "consent": False,
                }
            },
        }
        profile = build_profile(cfg, today=TODAY)
        self.assertEqual(profile["house_number"], "18A")
        self.assertEqual(profile["place_of_birth"], "Chengdu")
        self.assertEqual(profile["phone_device_type"], "Mobile")
        self.assertEqual(profile["current_employee"], "No")
        self.assertEqual(profile["us_person"], "No")
        self.assertEqual(profile["security_clearance"], "Yes")
        self.assertEqual(profile["consent"], "No")
        self.assertEqual(profile["resides_in_germany"], "Yes")

    def test_residence_requires_an_explicit_country(self):
        empty = build_profile({"applicant": {}}, today=TODAY)
        elsewhere = build_profile({"applicant": {"countryOfResidence": "China"}}, today=TODAY)
        self.assertEqual(empty["resides_in_germany"], "")
        self.assertEqual(elsewhere["resides_in_germany"], "No")

    def test_notice_period_takes_precedence_and_is_not_fabricated(self):
        cfg = {
            "applicant": {"availableInGermanyFrom": "2027-02-01"},
            "applications": {"screening": {"noticePeriod": "2 weeks", "earliestStartDate": "2027-01-01"}},
        }
        profile = build_profile(cfg, today=TODAY)
        self.assertEqual(profile["notice_period"], "2 weeks")
        self.assertEqual(profile["start_date"], "2026-12-26")

    def test_valid_full_date_fallback_is_used_without_notice_period(self):
        cfg = {
            "applicant": {"availableInGermanyFrom": "2027-03-01"},
            "applications": {"screening": {"earliestStartDate": "2027-01-15"}},
        }
        self.assertEqual(build_profile(cfg, today=TODAY)["start_date"], "2027-01-15")

    def test_applicant_date_fallback_is_used_when_screening_date_is_invalid(self):
        cfg = {
            "applicant": {"availableInGermanyFrom": "2027-03-01"},
            "applications": {"screening": {"earliestStartDate": "not-a-date"}},
        }
        self.assertEqual(build_profile(cfg, today=TODAY)["start_date"], "2027-03-01")

    def test_past_or_partial_dates_remain_blank(self):
        cfg = {
            "applicant": {"availableInGermanyFrom": "2026-12"},
            "applications": {"screening": {"earliestStartDate": "2026-12-11"}},
        }
        self.assertEqual(build_profile(cfg, today=TODAY)["start_date"], "")

    def test_ambiguous_notice_uses_only_a_valid_full_date_fallback(self):
        cfg = {
            "applicant": {},
            "applications": {"screening": {"noticePeriod": "as soon as possible", "earliestStartDate": "2027-01-02"}},
        }
        self.assertEqual(build_profile(cfg, today=TODAY)["start_date"], "2027-01-02")


if __name__ == "__main__":
    unittest.main()
