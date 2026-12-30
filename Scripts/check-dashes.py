#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
"""Fail when a tracked text file holds an em dash; licence texts are exempt.

Usage: Scripts/check-dashes.py
"""

import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
EXEMPT = ("LICENSE", "Platforms/Web/vendor/")


def main() -> int:
    """Entry point."""
    names = subprocess.run(["git", "-C", str(ROOT), "ls-files"], check=True, capture_output=True, text=True).stdout
    failed = False
    for name in names.splitlines():
        path = ROOT / name
        if name.startswith(EXEMPT) or not path.is_file():
            continue
        content = path.read_bytes()
        if b"\0" in content:  # an image, a sound or a font
            continue
        for number, line in enumerate(content.decode("utf-8", "ignore").splitlines(), 1):
            if "\u2014" in line:
                print(f"FAIL {name}:{number}: em dash")
                failed = True
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
