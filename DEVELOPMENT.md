<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# Development

## Prerequisites

- macOS 14 or later with Xcode and Swift 6.2 or newer, for the Apple games and
  the tests: the Command Line Tools alone have no XCTest.
- Node.js 22 or newer and the matching Swift WebAssembly SDK, for the browser
  game ([web guide](docs/Web.md)).
- SDL2, for the Linux game ([Linux guide](Platforms/Linux/README.md)).
- Python 3.10 or newer, for the checks.
- Or the development container in `.devcontainer/`, which has Swift 6.2 and
  runs the fuzz corpus. It cannot build the Apple games.

## Commands

`make help` lists every task. `make check` runs what CI runs on a Mac:

| Target | What it proves |
| :--- | :--- |
| `make hygiene` | The README follows the template, links resolve, versions agree, and no dependency was added |
| `make images` | Every image on cloudcdn.pro is the file kept here |
| `make advisories` | No pinned Swift package has a published advisory |
| `make lint` and `make lint-markdown` | Swift and Markdown style |
| `make quality` | Assets, translations, engine versions and npm advisories |
| `make coverage` | The tests pass and cover 100% of the application services |
| `make install-check` | The README's Install commands build the game |
| `make fuzz-replay` | Every saved fuzz input passes under AddressSanitizer |
| `make reproducible` | Two clones give the same release archive |
| `make web` | The browser game builds |

`make demo` plays the browser game and records `.github/demo.gif`; it needs
ffmpeg. `make linux` builds the Linux game.

## Releases

Work happens on `feat/v<next-version>`; versions move by `0.0.1`. The newest
heading of `CHANGELOG.md` is the version, and `Scripts/check-version.py` fails
when another file disagrees. A signed tag starts `release.yml`: it verifies the
signature against `KEYS.asc`, builds the Linux packages, and publishes them with
the source archive, an SPDX bill of materials, checksums and build provenance.
