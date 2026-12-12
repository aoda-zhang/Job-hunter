#!/usr/bin/env python3
"""Validate a completed job-audit.md before using it for readiness or dedupe."""

from __future__ import annotations

import re
import sys
from pathlib import Path

FALLBACK = 2
INVALID = 1
MARKER_RE = re.compile(
    r"^<!-- JOB_AUDIT_COMPLETE run_id=(\S+) titles=(\d+) cards=(\d+) unique=(\d+) -->$"
)
COUNTS_RE = re.compile(
    r"^This run:\s*(\d+)\s+search titles\s*[·|]\s*(\d+)\s+cards\s*[·|]\s*(\d+)\s+unique\b"
)
TITLE_HEADER = ["Search title", "Results", "Pages", "Cards", "New after dedupe"]
MERGED_PREFIX = ["#", "Company", "Title", "Link", "Search titles"]
MERGED_STATUS_HEADERS = {"Status", "Status / reason"}


class AuditError(ValueError):
    pass


def table_cells(line: str) -> list[str] | None:
    line = line.strip()
    if not (line.startswith("|") and line.endswith("|")):
        return None
    return [cell.strip() for cell in line[1:-1].split("|")]


def is_separator(cells: list[str]) -> bool:
    return bool(cells) and all(
        re.fullmatch(r":?-{3,}:?", cell.replace(" ", "")) for cell in cells
    )


def read_table(lines: list[str], header: list[str]) -> list[list[str]] | None:
    for index, line in enumerate(lines):
        if table_cells(line) != header:
            continue
        if index + 1 >= len(lines):
            raise AuditError("table has no separator row")
        separator = table_cells(lines[index + 1])
        if separator is None or len(separator) != len(header) or not is_separator(separator):
            raise AuditError("table separator is missing or malformed")
        rows: list[list[str]] = []
        cursor = index + 2
        while cursor < len(lines):
            cells = table_cells(lines[cursor])
            if cells is None:
                break
            if is_separator(cells):
                cursor += 1
                continue
            if len(cells) != len(header):
                raise AuditError("table row has the wrong number of columns")
            rows.append(cells)
            cursor += 1
        return rows
    return None


def read_merged_table(lines: list[str]) -> list[list[str]] | None:
    for index, line in enumerate(lines):
        cells = table_cells(line)
        if (
            cells is not None
            and len(cells) == 6
            and cells[:5] == MERGED_PREFIX
            and cells[5] in MERGED_STATUS_HEADERS
        ):
            header = cells
            if index + 1 >= len(lines):
                raise AuditError("merged list has no separator row")
            separator = table_cells(lines[index + 1])
            if separator is None or len(separator) != 6 or not is_separator(separator):
                raise AuditError("merged-list separator is missing or malformed")
            rows: list[list[str]] = []
            cursor = index + 2
            while cursor < len(lines):
                row = table_cells(lines[cursor])
                if row is None:
                    break
                if is_separator(row):
                    cursor += 1
                    continue
                if len(row) != len(header):
                    raise AuditError("merged-list row has the wrong number of columns")
                rows.append(row)
                cursor += 1
            return rows
    return None


def validate(run_dir: Path) -> int:
    audit_path = run_dir / "job-audit.md"
    if not audit_path.exists():
        print("FALLBACK: job-audit.md is missing; inspect report.md and use it only if it contains the complete dedupe set.")
        return FALLBACK

    content = audit_path.read_text(encoding="utf-8")
    if not content.strip():
        raise AuditError("job-audit.md is empty")

    lines = content.splitlines()
    merged_heading = any(line.strip() == "**Merged list**" for line in lines)
    merged_rows = read_merged_table(lines)
    if merged_rows is None and not merged_heading:
        print("FALLBACK: no merged-list table; inspect report.md and use it only if it contains the complete dedupe set.")
        return FALLBACK
    if merged_rows is None:
        raise AuditError("Merged list heading exists but its table is missing")
    if not merged_heading:
        raise AuditError("Merged list table is missing its heading")

    title_rows = read_table(lines, TITLE_HEADER)
    if title_rows is None:
        raise AuditError("per-title table is missing")

    nonempty = [line.strip() for line in lines if line.strip()]
    marker_matches = [MARKER_RE.fullmatch(line) for line in nonempty if "JOB_AUDIT_COMPLETE" in line]
    if len(marker_matches) != 1 or marker_matches[0] is None:
        raise AuditError("exactly one valid completion marker is required")
    marker_line = nonempty[-1]
    marker = MARKER_RE.fullmatch(marker_line)
    if marker is None:
        raise AuditError("completion marker must be the final non-empty line")

    run_id, titles_raw, cards_raw, unique_raw = marker.groups()
    titles, cards, unique = int(titles_raw), int(cards_raw), int(unique_raw)
    if titles < 1:
        raise AuditError("at least one configured search title is required")
    if run_id != run_dir.name:
        raise AuditError(f"run_id {run_id!r} does not match folder {run_dir.name!r}")

    if titles != len(title_rows):
        raise AuditError(f"title count mismatch: marker={titles}, rows={len(title_rows)}")

    card_counts: list[int] = []
    for row in title_rows:
        if any(not cell for cell in row):
            raise AuditError("per-title row contains an empty cell")
        if not row[3].isdigit():
            raise AuditError(f"Cards must be a non-negative integer: {row[3]!r}")
        if not row[4].isdigit():
            raise AuditError(f"New after dedupe must be a non-negative integer: {row[4]!r}")
        card_counts.append(int(row[3]))

    if sum(card_counts) != cards:
        raise AuditError(f"card count mismatch: marker={cards}, per-title sum={sum(card_counts)}")
    if unique != len(merged_rows):
        raise AuditError(f"unique count mismatch: marker={unique}, merged rows={len(merged_rows)}")
    if unique > cards:
        raise AuditError("unique count cannot exceed total cards")
    if cards > 0 and unique == 0:
        raise AuditError("non-zero cards require a merged-list row")

    for expected_number, row in enumerate(merged_rows, start=1):
        if row[0] != str(expected_number):
            raise AuditError("merged-list numbering must be sequential from 1")
        if any(not cell for cell in row[1:]):
            raise AuditError(f"merged-list row {expected_number} contains an empty cell")

    counts_lines = [line.strip() for line in lines if COUNTS_RE.match(line.strip())]
    if len(counts_lines) != 1:
        raise AuditError("exactly one machine-readable 'This run:' counts line is required")
    counts = COUNTS_RE.match(counts_lines[0])
    assert counts is not None
    line_counts = tuple(int(value) for value in counts.groups())
    if line_counts != (titles, cards, unique):
        raise AuditError(
            f"counts line mismatch: line={line_counts}, marker={(titles, cards, unique)}"
        )

    print(f"PASS: complete job audit ({titles} titles, {cards} cards, {unique} unique).")
    return 0


def main() -> int:
    if len(sys.argv) != 2:
        print("Usage: validate-job-audit.py <run-directory>", file=sys.stderr)
        return INVALID
    try:
        return validate(Path(sys.argv[1]))
    except (OSError, UnicodeError, AuditError) as exc:
        print(f"FAIL: invalid job-audit: {exc}", file=sys.stderr)
        return INVALID


if __name__ == "__main__":
    raise SystemExit(main())
