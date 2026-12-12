#!/usr/bin/env python3
"""Batch check for a run folder: no two cover letters may share the same P3.

Usage:
    python3 .opencode/skills/cover-letter/scripts/check_batch.py <run-or-day-folder>

The per-letter checker already requires P3 to name the company and use at least
two JD-specific terms. This batch check catches copy-paste across letters, which
is the other way a generic third paragraph slips through.
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path


def main(root: str) -> int:
    files = sorted(Path(root).rglob("cover-letter.json"))
    seen: dict[str, Path] = {}
    duplicates: list[tuple[Path, Path, str]] = []
    unreadable = 0

    for path in files:
        try:
            data = json.loads(path.read_text(encoding="utf-8"))
        except Exception as exc:  # noqa: BLE001
            unreadable += 1
            print(f"FAIL unreadable {path}: {exc}")
            continue
        text = re.sub(r"\s+", " ", data.get("contribution", "")).strip().lower()
        if not text:
            continue
        if text in seen:
            duplicates.append((path, seen[text], text[:140]))
        else:
            seen[text] = path

    print(f"batch: {len(files)} letters")
    for path, first, text in duplicates:
        print(f"FAIL duplicate P3: {path} == {first}")
        print(f"  {text}")

    ok = not duplicates and unreadable == 0
    result = "all checks passed" if ok else f"{len(duplicates)} duplicate(s), {unreadable} unreadable file(s)"
    print("RESULT:", result)
    return 0 if ok else 1


if __name__ == "__main__":
    if len(sys.argv) != 2:
        print(__doc__.strip())
        raise SystemExit(2)
    raise SystemExit(main(sys.argv[1]))
