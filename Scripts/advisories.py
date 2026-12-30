#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
"""Fail when a pinned Swift package has a published security advisory.

Swift has no audit command of its own. This asks OSV.dev, which carries the
GitHub Advisory Database's Swift entries, about every package and version
that a Package.resolved in the repository pins.

Usage: Scripts/advisories.py
"""

from __future__ import annotations

import json
import subprocess
import sys
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SERVICE = "https://api.osv.dev/v1/querybatch"


def pinned() -> list[tuple[str, str]]:
    """(package, version) for every pin in every Package.resolved."""
    listed = subprocess.run(
        ["git", "-C", str(ROOT), "ls-files", "*Package.resolved"], check=True, capture_output=True, text=True
    ).stdout.split()
    pins = set()
    for name in listed:
        for pin in json.loads((ROOT / name).read_text(encoding="utf-8"))["pins"]:
            location = pin["location"].removeprefix("https://").removesuffix(".git")
            pins.add((location, pin["state"]["version"]))
    return sorted(pins)


def advisories(pins: list[tuple[str, str]]) -> list[list[str]]:
    """Advisory identifiers for each pin, in the same order."""
    queries = [{"package": {"name": n, "ecosystem": "SwiftURL"}, "version": v} for n, v in pins]
    request = urllib.request.Request(
        SERVICE, json.dumps({"queries": queries}).encode(), {"Content-Type": "application/json"}
    )
    with urllib.request.urlopen(request, timeout=30) as response:
        results = json.load(response)["results"]
    return [[vuln["id"] for vuln in result.get("vulns", [])] for result in results]


def main() -> int:
    """Entry point."""
    pins = pinned()
    if not pins:
        print("ok: no Swift package is pinned, so there is none to check")
        return 0
    failed = False
    for (name, version), found in zip(pins, advisories(pins), strict=True):
        print(f"{name} {version}: {', '.join(found) if found else 'no known advisory'}")
        failed = failed or bool(found)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
