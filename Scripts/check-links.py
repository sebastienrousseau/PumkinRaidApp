#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
"""Fail when a Markdown file links to a file or heading that does not exist.

Checks every relative link and image, and every #anchor, in the Markdown git
tracks. Links to other sites are not fetched: an outage elsewhere must not
fail this build.

Usage: Scripts/check-links.py
"""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path
from urllib.parse import unquote

ROOT = Path(__file__).resolve().parent.parent
LINK = re.compile(r"!?\[(?:[^\[\]]|\[[^\]]*\])*\]\(<?([^)\s>]+)>?(?:\s+\"[^\"]*\")?\)|(?:href|src)=\"([^\"]+)\"")
FENCE = re.compile(r"(?ms)^(```|~~~).*?^\1\s*$")


def headings(text: str) -> set[str]:
    """Anchors GitHub gives the headings of a file."""
    anchors: set[str] = set()
    for title in re.findall(r"(?m)^#{1,6}\s+(.+?)\s*#*$", FENCE.sub("", text)):
        plain = re.sub(r"\[([^\]]*)\]\([^)]*\)|<[^>]+>|[`*]", r"\1", title).lower()
        slug = re.sub(r"[^\w\- ]", "", plain).replace(" ", "-")
        name, count = slug, 0
        while name in anchors:
            count += 1
            name = f"{slug}-{count}"
        anchors.add(name)
    return anchors | set(re.findall(r"\bid=\"([^\"]+)\"", text))


def broken(path: Path, tracked: set[Path]) -> list[str]:
    """Links of one file that lead nowhere."""
    text = path.read_text(encoding="utf-8")
    prose = re.sub(r"`[^`\n]*`", "", FENCE.sub("", text))
    found = []
    for match in LINK.finditer(prose):
        target = match.group(1) or match.group(2)
        if re.match(r"[a-z][a-z0-9+.-]*:|//", target):
            continue
        name, _, anchor = target.partition("#")
        resolved = (path.parent / unquote(name)).resolve() if name else path
        inside = resolved in tracked or any(resolved in file.parents for file in tracked)
        if not inside:
            found.append(f"{path.relative_to(ROOT)}: {target}: no such tracked file")
        elif anchor and resolved.suffix == ".md" and anchor not in headings(resolved.read_text(encoding="utf-8")):
            found.append(f"{path.relative_to(ROOT)}: {target}: no such heading")
    return found


def main() -> int:
    """Entry point."""
    listed = subprocess.run(["git", "-C", str(ROOT), "ls-files", "-z"], check=True, capture_output=True, text=True)
    tracked = {ROOT / name for name in listed.stdout.split("\0") if name and (ROOT / name).exists()}
    files = sorted(path for path in tracked if path.suffix == ".md")
    problems = [problem for path in files for problem in broken(path, tracked)]
    for problem in problems:
        print(f"FAIL {problem}")
    print(f"{len(files)} Markdown files, {len(problems)} broken links")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
