import sys
import unittest
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parents[1] / ".opencode" / "skills" / "cover-letter" / "scripts"
sys.path.insert(0, str(SCRIPTS))

from p3_validation import FOUNDATION, validate_hybrid_p3


class HybridP3ValidationTests(unittest.TestCase):
    def setUp(self):
        foundation = FOUNDATION["en"]
        self.data = {
            "language": "en",
            "p3_version": "hybrid_v1",
            "company": "Few&Far",
            "company_short": "Few&Far",
            "contribution": (
                foundation
                + " Few&Far's ambition to rebuild the accounting stack as an AI-native "
                "platform particularly interests me because it applies AI to improve how "
                "accounting firms manage complex operational workflows. I would welcome "
                "the opportunity to contribute to product capabilities that make "
                "accounting processes more efficient, reliable and intuitive for their users."
            ),
            "p3_review": {
                "selected_anchors": ["A", "B"],
                "anchor_rationale": "Product delivery and practical AI integration map to the role.",
                "company_evidence": "Few&Far is rebuilding the accounting stack as an AI-native platform.",
                "company_source_url": "https://www.example.com/product",
                "jd_role_evidence": "Build product features for accounting firms.",
            },
        }

    def test_valid_hybrid_p3_passes(self):
        self.assertEqual(validate_hybrid_p3(self.data), [])

    def test_foundation_is_immutable(self):
        data = dict(self.data)
        data["contribution"] = data["contribution"].replace(
            "I am particularly interested", "I am very interested", 1
        )
        self.assertTrue(any("immutable" in issue for issue in validate_hybrid_p3(data)))

    def test_only_one_or_two_known_anchors_are_allowed(self):
        data = dict(self.data)
        data["p3_review"] = dict(self.data["p3_review"], selected_anchors=["A", "B", "C"])
        self.assertTrue(any("selected_anchors" in issue for issue in validate_hybrid_p3(data)))

    def test_company_must_appear_in_company_alignment_sentence(self):
        data = dict(self.data)
        data["contribution"] = (
            FOUNDATION["en"]
            + " The company's product direction interests me because it addresses complex workflows. "
            + "I would welcome the opportunity to contribute to Few&Far's product capabilities."
        )
        self.assertTrue(any("company-alignment sentence" in issue for issue in validate_hybrid_p3(data)))

    def test_p2_evidence_must_not_be_repeated(self):
        data = dict(self.data)
        data["contribution"] += " This builds on my work at Manulife."
        self.assertTrue(any("P2 evidence" in issue for issue in validate_hybrid_p3(data)))

    def test_german_foundation_is_language_specific(self):
        data = {
            "language": "de",
            "p3_version": "hybrid_v1",
            "company": "Gofore",
            "company_short": "Gofore",
            "contribution": (
                FOUNDATION["de"]
                + " Gofore entwickelt digitale Lösungen für öffentliche und private Organisationen. "
                + "Ich möchte zu klaren und zuverlässigen Abläufen beitragen."
            ),
            "p3_review": {
                "selected_anchors": ["A"],
                "anchor_rationale": "Product engineering matches the role.",
                "company_evidence": "Gofore entwickelt digitale Lösungen für öffentliche und private Organisationen.",
                "company_source_url": "https://www.example.com/",
                "jd_role_evidence": "Entwicklung digitaler Produkte.",
            },
        }
        self.assertEqual(validate_hybrid_p3(data), [])


if __name__ == "__main__":
    unittest.main()
