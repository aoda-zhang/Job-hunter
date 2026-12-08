#!/usr/bin/env python3
"""Preview rendered cover letters without touching the originals.

P2 is identical across applications (apart from the JD language), so previews
show the rendered letter without evidence-pair or angle labels.

Usage:
    python3 .opencode/skills/cover-letter/scripts/preview.py <run-folder | letter.json>
    python3 .opencode/skills/cover-letter/scripts/preview.py <run-folder> --list

Options:
    --list    print one line per case (company, role, language)

Exit code:
    0 unless a letter cannot be rendered (then 1).
"""
from __future__ import annotations

import argparse
import json
import shutil
import sys
import tempfile
from pathlib import Path

import fitz

sys.path.insert(0, str(Path(__file__).resolve().parent))
from render import Letter, load_config  # noqa: E402


def cases(target: Path) -> list[Path]:
    if target.is_file():
        return [target]
    return sorted(target.rglob("cover-letter.json"))


def render_text(path: Path) -> str:
    data = json.loads(path.read_text(encoding="utf-8"))
    with tempfile.TemporaryDirectory(prefix="letter-preview-") as tmp:
        work = Path(tmp) / "cover-letter.json"
        shutil.copy(path, work)
        payload = json.loads(work.read_text(encoding="utf-8"))
        payload["__input_dir"] = str(work.parent)
        payload["__input_stem"] = work.stem
        out = Letter(payload, load_config()).render()
        doc = fitz.open(out)
        text = "\\n".join(page.get_text() for page in doc)
        doc.close()
        return text


def main() -> int:
    parser = argparse.ArgumentParser(description="Preview cover letters case by case.")
    parser.add_argument("target", help="run folder or a single cover-letter.json")
    parser.add_argument("--list", action="store_true", help="only list the cases")
    args = parser.parse_args()

    root = Path(args.target)
    if not root.exists():
        print(f"preview: path not found: {root}", file=sys.stderr)
        return 2

    found = cases(root)
    if not found:
        print(f"preview: no cover-letter.json under {root}", file=sys.stderr)
        return 2

    shown = 0
    failed = 0
    for path in found:
        data = json.loads(path.read_text(encoding="utf-8"))
        if not all(data.get(k) for k in ("company", "role", "language")):
            print(f"skip {path.parent.name}: incomplete stub JSON", file=sys.stderr)
            continue
        shown += 1
        company = data.get("company", "")
        role = data.get("role", "")
        language = data.get("language", "")
        if args.list:
            print(f"{path.parent.name}: {company} | {role} | {language}")
            continue
        print("=" * 78)
        print(f"case:     {path.parent.name}")
        print(f"company:  {company}")
        print(f"role:     {role}")
        print(f"language: {language} ({data.get('jd_language')})")
        print("-" * 78)
        try:
            print(render_text(path))
        except Exception as exc:  # noqa: BLE001
            failed += 1
            print(f"RENDER FAILED: {exc}", file=sys.stderr)
            continue

    if shown == 0:
        print("preview: no complete cover-letter JSON files found", file=sys.stderr)
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
