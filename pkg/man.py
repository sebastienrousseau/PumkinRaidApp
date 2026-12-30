#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
"""Write the man page and the Bash completion from the program's own --help.

The help text in Platforms/Linux/Sources/PumkinRaidLinux/LaunchOptions.swift is
the only place the options and controls are written down.

Usage: pkg/man.py <file with the output of `pumkin-raid --help`> <output folder>
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

SUMMARY = "arcade slicing game"


def rows(text: str, heading: str) -> list[tuple[str, str]]:
    """(term, meaning) for each line under a heading of the help text."""
    section = re.search(rf"(?ms)^{heading}:\n(.*?)(?:\n\n|\Z)", text)
    found = re.findall(r"(?m)^  (\S.*?) {2,}(\S.*)$", section.group(1)) if section else []
    if not found:
        raise SystemExit(f"the help text has no '{heading}:' section")
    return found


def roff(text: str) -> str:
    """Escape what roff would read as a command."""
    return text.replace("\\", "\\e").replace("-", "\\-")


def man(version: str, options: list[tuple[str, str]], controls: list[tuple[str, str]]) -> str:
    """The page, in the man macros."""
    lines = [f'.TH PUMKIN\\-RAID 6 "" "pumkin\\-raid {version}" "Games"', ".SH NAME", f"pumkin\\-raid \\- {SUMMARY}"]
    lines += [".SH SYNOPSIS", ".B pumkin\\-raid", "[option]"]
    for title, entries in (("OPTIONS", options), ("CONTROLS", controls)):
        lines.append(f".SH {title}")
        for term, meaning in entries:
            lines += [".TP", f".B {roff(term)}", roff(meaning)]
    return "\n".join(lines) + "\n"


def main(argv: list[str]) -> int:
    """Entry point."""
    source, output = Path(argv[0]), Path(argv[1])
    text = source.read_text(encoding="utf-8")
    version = text.split()[1]
    options = rows(text, "Options")
    (output / "pumkin-raid.6").write_text(man(version, options, rows(text, "Controls")), encoding="utf-8")
    words = " ".join(term for term, _ in options)
    (output / "pumkin-raid.bash").write_text(f'complete -W "{words}" pumkin-raid\n', encoding="utf-8")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
