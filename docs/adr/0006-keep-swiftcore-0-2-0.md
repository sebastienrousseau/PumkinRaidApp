<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# ADR 0006: Keep the SwiftCore Tag v0.2.0 for Now

- **Status**: Accepted
- **Date**: 2026-12-30

## Context

SwiftCore has a tag and a release `v0.2.0` on the same commit as `v0.0.4`.
SwiftPM reads `from: "0.0.x"` as "anything below 1.0.0", so an open range picks
0.2.0 and misses every newer version.

## Decision

The tag stays. SwiftCoreGames asks for SwiftCore 0.0.5 up to 0.1.0, and
SwiftCore's migration guide tells other users to do the same.

## Consequences

- The family always resolves a current SwiftCore.
- Nobody who pinned 0.2.0 loses their build.
- A project outside the family with an open range still gets the older code.
  Deleting the tag would fix that and is permanent, so it needs a new decision.
