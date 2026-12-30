<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# Packages

`linux-release.yml` builds the Linux game once and wraps it three times. Every
script reads the version from `CHANGELOG.md`.

| Package | Command | Checked in CI |
| :--- | :--- | :--- |
| Debian, Ubuntu | `pkg/deb/build.sh` | Built twice and compared byte for byte, installed, `pumkin-raid --version` run |
| Fedora | `pkg/rpm/build.sh` | Installed, `pumkin-raid --version` run |
| Arch Linux | `pkg/arch/build.sh` | Installed, `pumkin-raid --version` run |

Each script needs the built program and, next to it, `pumkin-raid.help`, the
output of `pumkin-raid --help`. `pkg/man.py` writes the man page and the Bash
completion from that text.

## What does not exist

- **A fully static program.** The Swift runtime is linked in, but SDL2 is not:
  it loads the graphics and sound drivers of the machine while it runs. A musl
  build could not load them.
- **Homebrew and Nix packages.** The Mac app needs a signature the project does
  not have yet ([release readiness](../docs/Release.md)), and nobody has asked
  for a Nix package.
- **A container image.** The game needs a screen and speakers.
- **A Repology entry.** No distribution carries the game, so there is nothing
  to track.
