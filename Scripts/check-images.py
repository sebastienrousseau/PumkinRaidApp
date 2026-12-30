#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
"""Fail when an image on cloudcdn.pro is missing or is not its source file.

Scripts/published-images.json maps each address to its source here. Every
cloudcdn.pro address used in a tracked README, page or style sheet has to be
in that map.

Usage: Scripts/check-images.py [--offline]   (--offline checks the map only)
"""

from __future__ import annotations

import json
import re
import subprocess
import sys
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ADDRESS = re.compile(r"https://cloudcdn\.pro/[\w./-]+\.(?:svg|png|jpg|gif|webp|avif)")


def used() -> set[str]:
    """Image addresses in the files a reader or a browser loads."""
    patterns = ["*.md", "*.html", "*.css"]
    listed = subprocess.run(["git", "-C", str(ROOT), "ls-files", *patterns], check=True, capture_output=True, text=True)
    paths = [ROOT / name for name in listed.stdout.splitlines()]
    return {found for path in paths if path.is_file() for found in ADDRESS.findall(path.read_text(encoding="utf-8"))}


def problem(address: str, source: Path) -> str | None:
    """What is wrong with one published image."""
    request = urllib.request.Request(address, headers={"User-Agent": "image-check"})
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            published = response.read()
    except urllib.error.URLError as error:
        return f"{address}: {error}"
    return None if published == source.read_bytes() else f"{address}: differs from {source.relative_to(ROOT)}"


def main(argv: list[str]) -> int:
    """Entry point."""
    images = json.loads((ROOT / "Scripts" / "published-images.json").read_text(encoding="utf-8"))
    problems = [f"{address}: not in published-images.json" for address in sorted(used() - images.keys())]
    problems += [f"{source}: source is missing" for source in images.values() if not (ROOT / source).is_file()]
    if "--offline" not in argv and not problems:
        problems += [found for address, source in images.items() if (found := problem(address, ROOT / source))]
    for entry in problems:
        print(f"FAIL {entry}")
    print(f"{len(images)} published images, {len(problems)} problems")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
