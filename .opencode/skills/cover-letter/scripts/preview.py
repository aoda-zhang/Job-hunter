#!/usr/bin/env python3
"""Preview rendered cover letters, one case at a time, without touching the originals.

Every letter is rendered from its cover-letter.json into a temporary directory and
printed as plain text, so you can read exactly what the fixed template produces
for each vacancy (P1, P2 with its evidence pair, P3, P4).

Usage:
    python3 .opencode/skills/cover-letter/scripts/preview.py <run-folder | letter.json>
    python3 .opencode/skills/cover-letter/scripts/preview.py <run-folder> --focus ai
    python3 .opencode/skills/cover-letter/scripts/preview.py <run-folder> --list

Options:
    --focus fullstack|frontend|backend|ai|quality|devops
    --list    print one line per case (company, role, language, evidence pair)

Exit code:
    0 always, unless a letter cannot be rendered (then 1).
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
from render import ANGLE_EVIDENCE, Letter, load_config  # noqa: E402

PAIR_ANGLE = {
    ("M1", "M2"): "full-stack / frontend / backend / architecture",
    ("M1", "M3"): "architecture / investment-fintech",
    ("M4", "M3"): "engineering quality",
    ("M5", "M4"): "AI-assisted engineering / collaboration",
    ("M4", "M1"): "cloud / DevOps / CI-CD",
    ("M1", "M4"): "automation / testing / cloud",
    ("M3", "M4"): "engineering quality",
    ("M5", "M1"): "AI-assisted engineering / full-stack",
    ("M1", "M5"): "full-stack / AI-assisted engineering",
    ("M2", "M1"): "full-stack / frontend / backend",
}


def focus_match(focus: str, role: str, ids: list[str], letter_angle: str = "") -> bool:
    if letter_angle:
        return letter_angle == focus
    role_l = (role or "").lower()
    pair = tuple(ids)
    if focus == "ai":
        return pair in {("M5", "M4"), ("M4", "M5")} or " ai" in f" {role_l}" or "ai " in role_l
    if focus == "quality":
        return pair in {("M4", "M3"), ("M3", "M4")}
    if focus == "devops":
        return pair in {("M4", "M1"), ("M1", "M4")}
    if focus == "frontend":
        return any(k in role_l for k in ("frontend", "front-end", "front end", "ui "))
    if focus == "fullstack":
        return any(k in role_l for k in ("fullstack", "full-stack", "full stack"))
    if focus == "backend":
        return any(k in role_l for k in ("backend", "back-end", "back end"))
    return True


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
        text = "\n".join(page.get_text() for page in doc)
        doc.close()
        return text


def main() -> int:
    parser = argparse.ArgumentParser(description="Preview cover letters case by case.")
    parser.add_argument("target", help="run folder or a single cover-letter.json")
    parser.add_argument("--focus", default="", help="fullstack|frontend|backend|ai|quality|devops")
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
        ids = list(data.get("evidence_ids") or [])
        letter_angle = data.get("angle") or ""
        if letter_angle in ANGLE_EVIDENCE:
            ids = list(ANGLE_EVIDENCE[letter_angle])
        role = data.get("role", "")
        if not ids:
            print(f"skip {path.parent.name}: no letter generated (stub JSON)", file=sys.stderr)
            continue
        if args.focus and not focus_match(args.focus, role, ids, letter_angle):
            continue
        shown += 1
        pair = "+".join(ids)
        angle = data.get("angle") or PAIR_ANGLE.get(tuple(ids), "")
        company = data.get("company", "")
        if args.list:
            print(f"{path.parent.name}: {company} | {role} | {data.get('language')} | {pair} | {angle}")
            continue
        print("=" * 78)
        print(f"case:     {path.parent.name}")
        print(f"company:  {company}")
        print(f"role:     {role}")
        print(f"language: {data.get('language')} ({data.get('jd_language')})")
        print(f"angle:    {data.get('angle') or '-'}")
        print(f"evidence: {pair}  -> {angle}")
        print("-" * 78)
        try:
            print(render_text(path))
        except Exception as exc:  # noqa: BLE001
            failed += 1
            print(f"RENDER FAILED: {exc}", file=sys.stderr)
            continue

    if args.focus and shown == 0:
        print(f"preview: no case matched --focus {args.focus}", file=sys.stderr)
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
