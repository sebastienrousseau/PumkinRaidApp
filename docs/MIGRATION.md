<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# Migration guide

## 0.0.5 to 0.0.9

Players need to do nothing: saves, scores and challenge codes still load.

If you build or host the game:

| Before | After |
| :--- | :--- |
| `Platforms/Linux/Scripts/build-deb.sh <version> amd64 <binary> <folder>` | `pkg/deb/build.sh <binary> <folder>`; the version comes from `CHANGELOG.md` |
| `Platforms/Linux/Scripts/build-rpm.sh`, `build-arch.sh` | `pkg/rpm/build.sh`, `pkg/arch/build.sh` |
| `from: "0.0.x"` for the SwiftCore packages | `.upToNextMinor(from: "0.0.x")`; delete a `Package.resolved` that names SwiftCore 0.2.0 |
| `GameEngineLib` | `SwiftCoreGames` |
| Pictures under `Platforms/Web/Web/assets` | cloudcdn.pro, with their sources in `Platforms/Web/Artwork` |

If you host the browser build behind a content security policy, `img-src` has to
allow `https://cloudcdn.pro`.
