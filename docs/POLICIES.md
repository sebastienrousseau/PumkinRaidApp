<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# Policies

## Minimum toolchain policy

| Toolchain | Minimum | Tested in CI | Raised by |
| :--- | :--- | :--- | :--- |
| Swift | 6.2 (`swift-tools-version`) | 6.2 and 6.4 for the Linux game, the current Xcode for the Apple games, 6.4 for WebAssembly | A release that says so under **Changed** |
| macOS, iOS, tvOS | 14, 17, 17 | Release builds of all three; the tests run on macOS | A release that says so under **Changed** |
| Linux | glibc 2.39 and SDL2 | Packages installed and run on Ubuntu 24.04, Fedora 44 and Arch | A release that says so under **Changed** |
| Browser | WebAssembly | Chromium, Firefox and WebKit | A release that says so under **Changed** |
| Node.js (browser build) | 22 | 22 and 24 | Never affects players |

## Interface policy

PumkinRaidApp is a program, so it has no public Swift interface: nothing
imports it, and an API reference and an API breakage check do not apply. The
libraries it is built from have both. What must not break here is a player's
data:

- a save from an earlier release still loads, which
  `AppModelTests` and `DailyChallengeStateTests` check;
- a challenge code from the same rules version still opens;
- `pumkin-raid --help` and `--version` keep their names.

A change to any of these needs an entry in [MIGRATION.md](MIGRATION.md).

## Coverage and fuzzing

- The tests cover 100% of the functions and lines of the application services;
  [Testing.md](Testing.md) says what that leaves out.
- ClusterFuzzLite fuzzes challenge codes and saved progress, on pull requests
  and every day. `make fuzz-replay` runs every input in `fuzz/corpus/` under
  AddressSanitizer. An input that finds a bug is added there with its fix.

## Images

Images are served from cloudcdn.pro only. A published name never changes its
content: a new picture gets a new version in its name, in
`Scripts/published-images.json`.
