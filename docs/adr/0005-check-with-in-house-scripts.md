<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# ADR 0005: Check the Repository With In-House Scripts

- **Status**: Accepted
- **Date**: 2026-12-30

## Context

L3 asks for link, dependency, advisory, fuzz, install and reproducibility
checks. Each has third-party tools, and each tool is code we would have to
trust in the build.

## Decision

- Write the checks as small Bash and Python scripts in `Scripts/`, the same
  ones SwiftCore, SwiftCoreGames and SwiftCoreWave use.
- Give them `make` targets and let CI call the targets.
- Look up advisories for Swift packages at OSV.dev, because Swift has no audit
  command, and use `npm audit` for the browser build.
- Keep dependencies on SwiftCore, SwiftCoreGames and SwiftCoreWave inside the
  0.0.x series (`.upToNextMinor`). An open upper bound once resolved SwiftCore
  to an old commit tagged 0.2.0.

## Consequences

No dependency is added; `Scripts/dependency-baseline.json` may only shrink. The
scripts are ours to maintain in four repositories.
