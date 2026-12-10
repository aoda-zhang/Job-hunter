#!/usr/bin/env python3
"""Reuse or refresh one vacancy's cover-letter PDF.

Discovery renders a PDF right after writing ``cover-letter.json``, but that JSON
can still be patched afterwards (check failures, wording fixes), which leaves the
stored PDF one revision behind. An apply pass only needs the PDF to match the
current JSON, so this helper renders only when the PDF is missing or older than
the JSON and otherwise leaves the existing file untouched: no model call, no
rewritten content, no rebuilt letter.

Usage::

    python3 ensure_pdf.py <cover-letter.json>

Prints ``reused <pdf>`` or ``rerendered <pdf>`` so the caller knows what to
upload. Any render failure is reported on stderr with a non-zero exit.
"""

from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent


def newest_pdf(folder: Path) -> Path | None:
    pdfs = [p for p in folder.glob("*.pdf") if p.is_file()]
    if not pdfs:
        return None
    return max(pdfs, key=lambda p: p.stat().st_mtime)


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: ensure_pdf.py <cover-letter.json>", file=sys.stderr)
        return 2
    json_path = Path(sys.argv[1]).expanduser().resolve()
    if not json_path.is_file():
        print(f"missing letter JSON: {json_path}", file=sys.stderr)
        return 2
    # Parse first: a corrupt JSON must fail here, not inside the renderer.
    json.loads(json_path.read_text(encoding="utf-8"))

    stale_after = json_path.stat().st_mtime
    pdf = newest_pdf(json_path.parent)
    if pdf is not None and pdf.stat().st_mtime >= stale_after:
        print(f"reused {pdf}")
        return 0

    run = subprocess.run(
        [sys.executable, str(HERE / "render.py"), str(json_path)],
        capture_output=True,
        text=True,
    )
    if run.returncode != 0:
        sys.stderr.write(run.stderr or run.stdout or "render.py failed\n")
        return run.returncode or 1
    printed = [line for line in run.stdout.splitlines() if line.strip()]
    if not printed or not Path(printed[-1]).is_file():
        sys.stderr.write("render.py produced no PDF\n")
        return 1
    print(f"rerendered {printed[-1]}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
