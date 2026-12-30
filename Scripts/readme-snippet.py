#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
"""Print the first code block of a README section that contains a text.

Usage: Scripts/readme-snippet.py <section> <text>
"""

import re
import sys
from pathlib import Path


def main(argv: list[str]) -> int:
    """Entry point."""
    section, text = argv
    readme = (Path(__file__).resolve().parent.parent / "README.md").read_text(encoding="utf-8")
    body = re.search(rf"(?ms)^## {re.escape(section)}$(.*?)(?=^## |\Z)", readme)
    blocks = re.findall(r"(?ms)^```(?:swift|bash)\n(.*?)^```", body.group(1)) if body else []
    for block in blocks:
        if text in block:
            print(block, end="")
            return 0
    print(f"README.md: no Swift or Bash block in '{section}' contains {text!r}", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
