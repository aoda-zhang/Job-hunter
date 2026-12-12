from __future__ import annotations

import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


SCRIPT = Path(__file__).with_name("validate-job-audit.py")
RUN_ID = "2026-12-12-2030"


def audit_text(*, titles: int = 1, cards: int = 1, unique: int = 1, marker: bool = True) -> str:
    title_rows = ""
    if titles:
        title_rows = "| JavaScript Developer | 99+ results | 4 | 1 | 1 |\n"
    merged_rows = ""
    if unique:
        merged_rows = "| 1 | Example GmbH | Frontend Engineer | [Open](https://example.com/jobs/1) | JavaScript Developer | sent to JD review |\n"
    text = (
        "# Job audit\n\n"
        "**Per-title table**\n"
        "| Search title | Results | Pages | Cards | New after dedupe |\n"
        "|---|---|---|---|---|\n"
        f"{title_rows}\n"
        "**Merged list**\n"
        "| # | Company | Title | Link | Search titles | Status / reason |\n"
        "|---|---|---|---|---|---|\n"
        f"{merged_rows}\n"
        f"This run: {titles} search titles · {cards} cards · {unique} unique · 0 removed by shallow filter\n"
    )
    if marker:
        text += f"\n<!-- JOB_AUDIT_COMPLETE run_id={RUN_ID} titles={titles} cards={cards} unique={unique} -->\n"
    return text


class ValidateJobAuditTests(unittest.TestCase):
    def run_validator(self, root: Path) -> subprocess.CompletedProcess[str]:
        return subprocess.run(
            [sys.executable, str(SCRIPT), str(root)],
            check=False,
            capture_output=True,
            text=True,
        )

    def test_valid_audit_passes(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp) / RUN_ID
            root.mkdir()
            (root / "job-audit.md").write_text(audit_text(), encoding="utf-8")
            result = self.run_validator(root)
            self.assertEqual(result.returncode, 0, result.stderr)

    def test_valid_zero_card_audit_passes(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp) / RUN_ID
            root.mkdir()
            (root / "job-audit.md").write_text(
                audit_text(cards=0, unique=0).replace("| JavaScript Developer | 99+ results | 4 | 1 | 1 |", "| JavaScript Developer | 0 results | 0 | 0 | 0 |"),
                encoding="utf-8",
            )
            result = self.run_validator(root)
            self.assertEqual(result.returncode, 0, result.stderr)

    def test_missing_audit_allows_documented_fallback(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp) / RUN_ID
            root.mkdir()
            result = self.run_validator(root)
            self.assertEqual(result.returncode, 2)

    def test_legacy_audit_without_merged_list_allows_fallback(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp) / RUN_ID
            root.mkdir()
            (root / "job-audit.md").write_text("# Legacy notes\nNo merged table yet.\n", encoding="utf-8")
            result = self.run_validator(root)
            self.assertEqual(result.returncode, 2)

    def test_empty_existing_audit_is_invalid(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp) / RUN_ID
            root.mkdir()
            (root / "job-audit.md").write_text("", encoding="utf-8")
            result = self.run_validator(root)
            self.assertEqual(result.returncode, 1)

    def test_header_only_merged_list_is_invalid(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp) / RUN_ID
            root.mkdir()
            text = audit_text(unique=0, cards=0).replace("<!-- JOB_AUDIT_COMPLETE", "<!-- JOB_AUDIT_COMPLETE")
            text = text.replace("<!-- JOB_AUDIT_COMPLETE", "<!-- JOB_AUDIT_COMPLETE", 1)
            text = text.replace("| 1 | Example GmbH | Frontend Engineer | [Open](https://example.com/jobs/1) | JavaScript Developer | sent to JD review |\n", "")
            (root / "job-audit.md").write_text(text.replace("unique=0", "unique=1"), encoding="utf-8")
            result = self.run_validator(root)
            self.assertEqual(result.returncode, 1)

    def test_truncated_merged_list_is_invalid(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp) / RUN_ID
            root.mkdir()
            text = audit_text(cards=2, unique=2).replace("| JavaScript Developer | 99+ results | 4 | 1 | 1 |", "| JavaScript Developer | 99+ results | 4 | 2 | 2 |")
            (root / "job-audit.md").write_text(text, encoding="utf-8")
            result = self.run_validator(root)
            self.assertEqual(result.returncode, 1)

    def test_counts_mismatch_is_invalid(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp) / RUN_ID
            root.mkdir()
            text = audit_text().replace("cards=1 unique=1", "cards=2 unique=1")
            (root / "job-audit.md").write_text(text, encoding="utf-8")
            result = self.run_validator(root)
            self.assertEqual(result.returncode, 1)

    def test_missing_marker_is_invalid(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp) / RUN_ID
            root.mkdir()
            (root / "job-audit.md").write_text(audit_text(marker=False), encoding="utf-8")
            result = self.run_validator(root)
            self.assertEqual(result.returncode, 1)

    def test_run_id_mismatch_is_invalid(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp) / RUN_ID
            root.mkdir()
            (root / "job-audit.md").write_text(
                audit_text().replace(f"run_id={RUN_ID}", "run_id=wrong-run"),
                encoding="utf-8",
            )
            result = self.run_validator(root)
            self.assertEqual(result.returncode, 1)


if __name__ == "__main__":
    unittest.main()
