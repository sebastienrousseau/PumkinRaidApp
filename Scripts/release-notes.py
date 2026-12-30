#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
"""Write the notes of a release in the portfolio's fixed order.

Highlights are the bold bullets of the version's CHANGELOG.md section. The
list of changes comes from GitHub (`gh`), the checksums from SHA256SUMS.

Usage: Scripts/release-notes.py <owner/repo> <version> <SHA256SUMS>
"""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def highlights(version: str) -> str:
    """Up to four bold bullets of the version's section."""
    text = (ROOT / "CHANGELOG.md").read_text(encoding="utf-8")
    section = re.search(rf"(?ms)^## \[{re.escape(version)}\].*?$(.*?)(?=^## \[|\Z)", text)
    if not section:
        raise SystemExit(f"CHANGELOG.md has no section for {version}")
    bullets = re.findall(r"(?ms)^- (\*\*.*?)(?=^- |^#|^\s*$|\Z)", section.group(1))
    if not bullets:
        raise SystemExit(f"CHANGELOG.md section {version} has no '- **headline**' bullet")
    return "\n".join("* " + " ".join(bullet.split()) for bullet in bullets[:4])


def changes(repository: str, version: str) -> str:
    """GitHub's own list of changes, contributors and comparison link."""
    call = ["gh", "api", f"repos/{repository}/releases/generate-notes", "-f", f"tag_name=v{version}", "--jq", ".body"]
    return subprocess.run(call, check=True, capture_output=True, text=True).stdout.strip()


def main(argv: list[str]) -> int:
    """Entry point."""
    repository, version, sums = argv
    body, _, link = changes(repository, version).partition("**Full Changelog**")
    parts = [
        f"## Highlights ⭐️\n\n{highlights(version)}",
        body.strip(),
        "## Checksums\n\nSHA-256 of every asset attached to this release:\n\n"
        f"```text\n{Path(sums).read_text(encoding='utf-8').strip()}\n```",
        f"**Full Changelog**{link}",
    ]
    print("\n\n".join(part for part in parts if part))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
