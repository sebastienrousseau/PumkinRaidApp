#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
"""Write an SPDX 2.3 bill of materials for a release archive.

Lists the project, with the SHA-256 of its archive, and every package the
lockfiles of the Apple and Linux games pin, with its commit. The date is the commit's, so the same
commit gives the same file.

Usage: Scripts/sbom.py <name> <version> <archive> > sbom.spdx.json
"""

from __future__ import annotations

import hashlib
import json
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OWNER = "https://github.com/sebastienrousseau"


def git(*args: str) -> str:
    """Output of a git command run in the repository."""
    return subprocess.run(["git", "-C", str(ROOT), *args], check=True, capture_output=True, text=True).stdout.strip()


def package(name: str, version: str, location: str, extra: dict) -> dict:
    """One SPDX package entry."""
    path = location.removeprefix("https://").removesuffix(".git")
    purl = {
        "referenceCategory": "PACKAGE-MANAGER",
        "referenceType": "purl",
        "referenceLocator": f"pkg:swift/{path}@{version}",
    }
    entry = {
        "SPDXID": f"SPDXRef-Package-{name}",
        "name": name,
        "versionInfo": version,
        "downloadLocation": f"git+{location}@v{version}",
        "filesAnalyzed": False,
        "licenseConcluded": "NOASSERTION",
        "licenseDeclared": "NOASSERTION",
        "copyrightText": "NOASSERTION",
        "externalRefs": [purl],
    }
    return entry | extra


def pinned() -> list[dict]:
    """The packages the Apple and Linux games pin, each once."""
    pins = {}
    for name in ("Package.resolved", "Platforms/Linux/Package.resolved"):
        for pin in json.loads((ROOT / name).read_text(encoding="utf-8"))["pins"]:
            pins[pin["identity"], pin["state"]["version"]] = pin
    return [
        package(
            pin["identity"],
            pin["state"]["version"],
            pin["location"],
            {"sourceInfo": f"git commit {pin['state']['revision']}"},
        )
        for _, pin in sorted(pins.items())
    ]


def main(argv: list[str]) -> int:
    """Entry point."""
    name, version, archive = argv
    digest = hashlib.sha256(Path(archive).read_bytes()).hexdigest()
    root = package(
        name,
        version,
        f"{OWNER}/{name}.git",
        {
            "licenseDeclared": "Apache-2.0 OR MIT",
            "packageFileName": Path(archive).name,
            "checksums": [{"algorithm": "SHA256", "checksumValue": digest}],
        },
    )
    packages = pinned()
    describes = {
        "spdxElementId": "SPDXRef-DOCUMENT",
        "relationshipType": "DESCRIBES",
        "relatedSpdxElement": root["SPDXID"],
    }
    depends = [
        {
            "spdxElementId": root["SPDXID"],
            "relationshipType": "DEPENDS_ON",
            "relatedSpdxElement": entry["SPDXID"],
        }
        for entry in packages
    ]
    created = datetime.fromtimestamp(int(git("log", "-1", "--format=%ct")), timezone.utc)
    document = {
        "spdxVersion": "SPDX-2.3",
        "dataLicense": "CC0-1.0",
        "SPDXID": "SPDXRef-DOCUMENT",
        "name": f"{name}-{version}",
        "documentNamespace": f"{OWNER}/{name}/releases/tag/v{version}#{digest}",
        "creationInfo": {
            "created": created.strftime("%Y-%m-%dT%H:%M:%SZ"),
            "creators": [f"Tool: {name}/Scripts/sbom.py"],
        },
        "packages": [root, *packages],
        "relationships": [describes, *depends],
    }
    print(json.dumps(document, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
