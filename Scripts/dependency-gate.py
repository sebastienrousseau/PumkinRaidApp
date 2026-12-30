#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
"""Fail when the repository gains a third-party dependency.

Counts Swift packages, npm packages, GitHub Actions, container images and the
tools a workflow installs, and compares them with
Scripts/dependency-baseline.json, which may only shrink. Actions must be
pinned to a commit, and images to a digest.

Usage: Scripts/dependency-gate.py [--shrink]
  --shrink  remove baseline entries the repository no longer uses
"""

from __future__ import annotations

import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BASELINE = ROOT / "Scripts" / "dependency-baseline.json"
IMAGE = re.compile(r"(?m)(?:^\s*-?\s*(?:image|container):|^FROM|^\s*\"image\":)\s*\"?([\w./-]+(?::[\w.-]+)?(?:@sha256:\w+)?)")
TOOLS = (
    r"(?:npx --yes|npx) ((?:@[\w-]+/)?[\w-]+)",
    r"brew install ([\w ]+)",
    r"https://github\.com/([\w-]+/[\w.-]+)/releases/download",
)


def tracked(*patterns: str) -> list[Path]:
    """Tracked files that match the patterns."""
    out = subprocess.run(["git", "-C", str(ROOT), "ls-files", *patterns], check=True, capture_output=True, text=True)
    return [ROOT / name for name in out.stdout.splitlines() if (ROOT / name).exists()]


def packages() -> dict[str, set[str]]:
    """Swift and npm packages the lockfiles pin."""
    swift, npm = set(), set()
    for path in tracked("*Package.resolved"):
        swift |= {pin["location"].removesuffix(".git") for pin in json.loads(path.read_text())["pins"]}
    for path in tracked("*package-lock.json"):
        npm |= {name.split("node_modules/")[-1] for name in json.loads(path.read_text())["packages"] if name}
    return {"swift": swift, "npm": npm}


def automation() -> tuple[dict[str, set[str]], list[str]]:
    """Actions, images and tools in use, and those that are not pinned."""
    actions, images, tools, loose = set(), set(), set(), []
    files = tracked(".github/workflows/*", ".clusterfuzzlite/Dockerfile", ".devcontainer/*.json", "Makefile", "Scripts/*.sh")
    for path in files:
        text = path.read_text(encoding="utf-8")
        name = path.relative_to(ROOT)
        for action, ref in re.findall(r"uses:\s*([\w.-]+/[\w./-]+)@(\S+)", text):
            actions.add("/".join(action.split("/")[:2]))
            if not re.fullmatch(r"[0-9a-f]{40}", ref):
                loose.append(f"{name}: {action}@{ref} is not pinned to a commit")
        for image in IMAGE.findall(text):
            images.add(re.split(r"[:@]", image)[0])
            if "@sha256:" not in image:
                loose.append(f"{name}: image {image} is not pinned to a digest")
        for pattern in TOOLS:
            tools |= {tool for found in re.findall(pattern, text) for tool in found.split()}
    return {"actions": actions, "images": images, "tools": tools}, loose


def main(argv: list[str]) -> int:
    """Entry point."""
    used, problems = automation()
    used |= packages()
    baseline = {kind: set(names) for kind, names in json.loads(BASELINE.read_text()).items()}
    for kind in sorted(used):
        allowed = baseline.get(kind, set())
        problems += [f"new {kind} dependency: {name}" for name in sorted(used[kind] - allowed)]
        gone = sorted(allowed - used[kind])
        if gone and "--shrink" not in argv:
            problems += [f"baseline lists {kind} {name}, no longer used: run with --shrink" for name in gone]
    for problem in problems:
        print(f"FAIL {problem}")
    if "--shrink" in argv and not problems:
        kept = {kind: sorted(baseline.get(kind, set()) & used[kind]) for kind in sorted(used)}
        BASELINE.write_text(json.dumps(kept, indent=2) + "\n", encoding="utf-8")
    print("dependencies: " + ", ".join(f"{len(names)} {kind}" for kind, names in sorted(used.items())))
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
