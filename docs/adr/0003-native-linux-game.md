<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# ADR 0003: Ship a Native Linux Game on SDL2

- **Status**: Accepted
- **Date**: 2026-12-15 (recorded 2026-12-30)

## Context

The rules run anywhere Swift does, but SwiftUI and SpriteKit are Apple only.
Linux players had the browser game, without packages or full-screen play.

## Decision

- Write a third host against SDL2, through a module map in this repository and
  no Swift package.
- Link the Swift runtime into the program, and SDL2 as a shared library.
- Build deb, rpm and Arch packages from one program (`pkg/`).

## Consequences

The packages need no Swift runtime on the machine. The program is not fully
static: SDL2 loads the graphics and sound drivers while it runs, which a static
musl build cannot do. So the "static binary" part of L3 stays unmet on purpose.
