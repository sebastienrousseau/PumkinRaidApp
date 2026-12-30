<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# ADR 0004: Serve Images From cloudcdn.pro

- **Status**: Accepted
- **Date**: 2026-12-30

## Context

The portfolio serves every image from cloudcdn.pro. The browser game and the
README loaded theirs from this repository. `NOTICE.md` asks for a review of the
artwork's rights before it is published; the owner confirmed on 2026-12-30 that
they hold the rights to these pictures.

## Decision

- The page, its style sheet and the README name images on cloudcdn.pro. A name
  carries the version that introduced it, because published files never change.
- The sources stay here: `Platforms/Web/Artwork/`, `docs/assets/` and
  `.github/demo.gif`. `Scripts/published-images.json` maps each address to its
  source, and `make images` fails when the two differ.
- Sound, fonts and the pictures inside the Apple and Linux programs stay in the
  repository: they are shipped in the program and work offline.
- The browser game draws a plain shape for a picture that did not load.

## Consequences

The game page now depends on a second host. A failed picture used to stop the
drawing loop with an exception; a browser test blocks the host and checks that
the game still runs.
