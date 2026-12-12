from __future__ import annotations

import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


SCRIPT = Path(__file__).with_name("check_batch.py")


class CheckBatchTests(unittest.TestCase):
    def run_batch(self, root: Path) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [sys.executable, str(SCRIPT), str(root)],
            check=False,
            capture_output=True,
            text=True,
        )

    def test_unreadable_json_fails_batch(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            (root / "cover-letter.json").write_text("{ invalid", encoding="utf-8")

            result = self.run_batch(root)

            self.assertEqual(result.returncode, 1)
            self.assertIn("FAIL unreadable", result.stdout)
            self.assertIn("1 unreadable file(s)", result.stdout)

    def test_unreadable_json_fails_even_with_valid_letter(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            (root / "valid").mkdir()
            (root / "broken").mkdir()
            (root / "valid" / "cover-letter.json").write_text(
                json.dumps({"contribution": "A distinct company-specific contribution."}),
                encoding="utf-8",
            )
            (root / "broken" / "cover-letter.json").write_text("{", encoding="utf-8")

            result = self.run_batch(root)

            self.assertEqual(result.returncode, 1)
            self.assertIn("1 unreadable file(s)", result.stdout)

    def test_valid_unique_letters_pass(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            for name, contribution in (
                ("one", "Build reliable customer-facing products."),
                ("two", "Improve data workflows across internal teams."),
            ):
                folder = root / name
                folder.mkdir()
                (folder / "cover-letter.json").write_text(
                    json.dumps({"contribution": contribution}),
                    encoding="utf-8",
                )

            result = self.run_batch(root)

            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertIn("all checks passed", result.stdout)

    def test_duplicate_letters_still_fail(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            for name in ("one", "two"):
                folder = root / name
                folder.mkdir()
                (folder / "cover-letter.json").write_text(
                    json.dumps({"contribution": "Same contribution"}),
                    encoding="utf-8",
                )

            result = self.run_batch(root)

            self.assertEqual(result.returncode, 1)
            self.assertIn("FAIL duplicate P3", result.stdout)


if __name__ == "__main__":
    unittest.main()
