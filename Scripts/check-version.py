#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
"""Fail when two places name different versions of this project.

The newest CHANGELOG.md heading is the version. Every pattern below has to
match its file, and name that version.

Usage: Scripts/check-version.py [expected-version]
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
NUMBER = r"(\d+\.\d+\.\d+)"
PLACES = {
    "CITATION.cff": rf"(?m)^version: {NUMBER}$",
    "Platforms/Linux/Sources/PumkinRaidLinux/LaunchOptions.swift": rf"version = \"{NUMBER}\"",
}


def main(argv: list[str]) -> int:
    """Entry point."""
    heading = re.search(rf"(?m)^## \[{NUMBER}\]", (ROOT / "CHANGELOG.md").read_text(encoding="utf-8"))
    version = heading.group(1) if heading else "none"
    problems = []
    if argv and argv[0] != version:
        problems.append(f"CHANGELOG.md: newest section is {version}, expected {argv[0]}")
    for name, pattern in PLACES.items():
        found = re.findall(pattern, (ROOT / name).read_text(encoding="utf-8"))
        if not found:
            problems.append(f"{name}: no version found")
        problems += [f"{name}: names {value}, not {version}" for value in found if value != version]
    for problem in problems:
        print(f"FAIL {problem}")
    if not problems:
        print(f"ok: every file names {version}")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
