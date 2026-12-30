<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

<p align="center">
  <img src="https://cloudcdn.pro/pumkinraidapp/v1/logos/pumkinraidapp.svg" alt="PumkinRaidApp logo" width="128" />
</p>

<h1 align="center">PumkinRaidApp</h1>

<p align="center">
  A pure-Swift Apple game and WebAssembly arcade experience built on SwiftCoreGames.
</p>

<p align="center">
  <a href="https://github.com/sebastienrousseau/PumkinRaidApp/actions"><img src="https://img.shields.io/github/actions/workflow/status/sebastienrousseau/PumkinRaidApp/swift.yml?style=for-the-badge&logo=github" alt="Build" height="28" /></a>
  <a href="#requirements"><img src="https://img.shields.io/badge/platforms-iOS%20%7C%20iPadOS%20%7C%20tvOS%20%7C%20macOS%20%7C%20Linux%20%7C%20Web-blue.svg?style=for-the-badge" alt="Platforms" height="28" /></a>
  <a href="https://scorecard.dev/viewer/?uri=github.com/sebastienrousseau/PumkinRaidApp"><img src="https://img.shields.io/ossf-scorecard/github.com/sebastienrousseau/PumkinRaidApp?style=for-the-badge&label=OpenSSF%20Scorecard&logo=openssf" alt="OpenSSF Scorecard" height="28" /></a>
  <a href="https://www.bestpractices.dev/projects/18107"><img src="https://www.bestpractices.dev/projects/18107/badge" alt="OpenSSF Best Practices" height="28" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0%20OR%20MIT-blue.svg?style=for-the-badge" alt="License: Apache-2.0 OR MIT" height="28" /></a>
  <a href="Package.swift"><img src="https://img.shields.io/badge/Swift-6.2+-93450a.svg?style=for-the-badge&logo=swift" alt="Swift 6.2+" height="28" /></a>
</p>

<p align="center">
  <img src="https://cloudcdn.pro/pumkinraidapp/v1/images/demo-0.0.9.gif" alt="Pumkin Raid arcade gameplay demonstration" width="100%" />
</p>

---

## Contents

**Getting started**

- [Install](#install): packages and source
- [Requirements](#requirements): toolchain, platforms
- [Quick Start](#quick-start): play it on a Mac

**The PumkinRaidApp ecosystem**

- [The PumkinRaidApp ecosystem](#the-pumkinraidapp-ecosystem): the packages it is built on

**Reference**

- [Capabilities at a glance](#capabilities-at-a-glance): controls on each platform
- [Ecosystem comparison](#ecosystem-comparison): what has and has not been compared
- [Benchmarks](#benchmarks): the budgets the game holds
- [Features](#features): gameplay and technical capabilities
- [Configuration](#configuration): signing, sandbox and settings
- [Examples](#examples): building for each platform

**Operational**

- [When not to use PumkinRaidApp](#when-not-to-use-pumkinraidapp): limitations
- [Development](#development): layout and checks
- [Security](#security): reporting vulnerabilities
- [Documentation](#documentation): reference guides
- [Stability guarantees](#stability-guarantees): what may change
- [License](#license): code and artwork

---

## Install

Play the browser build at
<https://sebastienrousseau.com/PumkinRaidApp/>, or build the game from source:

```bash
git clone https://github.com/sebastienrousseau/PumkinRaidApp.git
cd PumkinRaidApp
swift build -c release
```

Linux packages (`.deb`, `.rpm`, Arch) are attached to each release from 0.0.9
on; [`pkg/`](pkg/README.md) builds them by hand. The game is in no distribution,
so there is no Repology page for it.

---

## Requirements

| Target | Needs |
| :--- | :--- |
| macOS 14, iOS 17, tvOS 17 or later | Xcode with Swift 6.2 or later |
| Browser | Swift 6.2 or later, its WebAssembly SDK, Node.js 22 or later |
| Linux | Swift 6.2 or later, SDL2 |

The [toolchain policy](docs/POLICIES.md) says which versions CI tests and when
a minimum may rise.

---

## Quick Start

Open `Package.swift` with Xcode or run the CLI executable:

```bash
swift run PumkinRaidApp
```

Steer with the arrow keys or the mouse, and click or drag through pumpkins.

---

## The PumkinRaidApp ecosystem

The game rules live outside this repository, in packages with no dependency on
SpriteKit, SwiftUI, UIKit or AppKit.

| Component | Purpose | Use case |
| :--- | :--- | :--- |
| [SwiftCoreGames](https://github.com/sebastienrousseau/SwiftCoreGames) | Deterministic, renderer-independent game engine | Rules, spawning, combos, ranking |
| [SwiftCoreWave](https://github.com/sebastienrousseau/SwiftCoreWave) | WAV and PCM audio processing | Sound |
| [SwiftCore](https://github.com/sebastienrousseau/SwiftCore) | Clocks, random generators, digests, versioned storage | Daily challenges and saves |

---

## Capabilities at a glance

| Platform | Move | Attack |
| :--- | :--- | :--- |
| macOS | Arrow keys, WASD, or mouse drag | Click to boom; drag through to slice |
| iPhone / iPad | Finger drag, hardware keyboard, or tilt | Tap to boom; swipe to slice |
| Apple TV | Siri Remote D-pad or game controller | Remote/controller selection and gestures |
| HTML5 | Arrow keys, WASD, touch, or mouse | Drag to slice; Space dashes, Return shrieks |
| Linux | Arrow keys, WASD, or mouse drag | Drag to slice; Space shrieks |

---

## Ecosystem comparison

PumkinRaidApp is a game, not a library, and has not been measured against other
games or engines, so this README makes no comparison.

---

## Benchmarks

These are budgets the code enforces, not measured frame rates; device
measurements are still to be recorded
([performance guide](docs/Performance.md)).

| Resource | Budget |
| :--- | ---: |
| Simulation | 60 ticks per second |
| Catch-up | 6 ticks per frame |
| Transient effects | 96 nodes |
| Simultaneous sounds | 12 voices |

---

## Features

Pumkin Raid is a pure-Swift game for Apple devices, Linux and the browser, built on the first-party `SwiftCoreGames` package. Guide a ghost through an escalating raid using keyboard, pointer, touch, motion, or an Apple TV controller.

This repository is a modern rewrite of the original cocos2d game, rebuilt from scratch with clean architectural separation. The interaction benchmark is the immediacy and clarity of premium arcade games: fast restarts, readable HUDs, fair randomness, combos, responsive feedback, and short sessions that invite one more run.

- Pure-Swift reusable [`SwiftCoreGames`](https://github.com/sebastienrousseau/SwiftCoreGames) for deterministic simulation, semantic input, replay verification, safe waves, scoring, combos, difficulty, and local rankings.
- SwiftUI navigation, SpriteKit gameplay, AVFoundation audio, Core Motion input, GameController support, and native AppKit keyboard event capture.
- Anti-repeat seven-lane spawn director with standard, swift, drifting, and heavy pumpkins; every run is unpredictable and reproducible from its seed.
- Responsive phone, tablet, desktop, TV, and ultrawide layouts with adaptive source artwork and normalized gameplay coordinates.
- Versioned profile progression, missions, cosmetic unlocks, and separate assisted and standard top-ten boards for every game mode.
- Optional Game Center leaderboards and achievements with replay-digest score context.
- First-run ghost school, pause/resume lifecycle, scalable accessibility controls, reduced motion, high contrast, captions, and input sensitivity.
- Swift WebAssembly Canvas host with keyboard, touch, and mouse controls, an optimized Vite release bundle, and real browser tests.
- UTC daily streaks, replay-backed friend challenges, functional cosmetic loadouts, five mechanically distinct modes, and deterministic same-seed competition.
- Swift 6 concurrency, deterministic unit tests, CI, security policy, and contributor documentation.

---

## Configuration

- **Players** set controls, contrast, motion and captions in the game.
- **Signing:** choose your development team in Xcode; the entitlements are in
  [`Configuration/`](Configuration).
- **Game Center** is optional ([setup](docs/GameCenter.md)); without it, scores
  stay on the device.

---

## Examples

### iPhone and iPad

The Swift package can be opened directly in Xcode. An optional generated project is also available:

```bash
brew install xcodegen
xcodegen generate
open PumkinRaidApp.xcodeproj
```

Choose a development team, then run the `PumkinRaidApp` scheme on iOS 17+.

### Apple TV

Open `Package.swift` in Xcode, select the `PumkinRaidApp` product and an Apple TV 17+ destination. The shared app source conditionally enables GameController and remote input without forking gameplay rules.

### HTML5 Web Target

The browser build runs via Swift WebAssembly and Vite:

```bash
cd Platforms/Web
npm install
npm run test:browsers
```

---

## When not to use PumkinRaidApp

- **You want a general game engine.** Use
  [SwiftCoreGames](https://github.com/sebastienrousseau/SwiftCoreGames) directly.
- **You want to reuse the artwork or music.** Their terms are separate from the
  code's; read [`NOTICE.md`](NOTICE.md) first.
- **You want it from the App Store.** Signing and store records are not done yet
  ([release readiness](docs/Release.md)).

---

## Development

Read our [Development Guide](DEVELOPMENT.md) and [Contributing Guide](CONTRIBUTING.md) for local environment setup.

### Repository layout

```text
PumkinRaidApp/
├── .github/workflows/          Continuous integration
├── docs/                       Architecture, decisions, plan and guides
├── fuzz/                       Fuzz target and saved inputs
├── pkg/                        Linux packages
├── Platforms/Linux/            Linux game (SDL2)
├── Platforms/Web/              Swift WebAssembly browser executable
├── Sources/PumkinRaidApp/      Apple app, renderer, input, audio, resources
├── Package.swift               Canonical Swift package
└── project.yml                 Optional generated iOS Xcode project
```

### Validation

```bash
make check
```

---

## Security

Report vulnerabilities according to [`SECURITY.md`](SECURITY.md). Releases are
signed and carry checksums, an SPDX bill of materials and build provenance;
[Verifying](docs/VERIFYING.md) shows how to check them.

---

## Documentation

- [Architecture Guide](docs/ARCHITECTURE.md)
- [Design System](docs/DesignSystem.md)
- [Web Guide](docs/Web.md)
- [Asset Provenance](docs/AssetProvenance.md)
- [Player guide](https://sebastienrousseau.com/PumkinRaidApp/guide.html)
- [Decision records](docs/adr/)
- [Policies](docs/POLICIES.md) and [migration guide](docs/MIGRATION.md)
- [Implementation plan](docs/IMPLEMENTATION-PLAN.md) for the whole family
- [Changelog](CHANGELOG.md)

---

## Stability guarantees

- **Versions** move in `0.0.1` steps. Before 1.0.0 any release may change
  gameplay, scoring or saved data formats.
- **Saves** are versioned: an older save is migrated, and a corrupt one is
  recovered.
- **Runs** are reproducible from their seed on the same version.

---

## License

Copyright © 2026 <a href="https://sebastienrousseau.com/" rel="author">Sebastien Rousseau</a>. All rights reserved.

Source code is dual-licensed under the [Apache License, Version 2.0](LICENSE-APACHE) or the [MIT License](LICENSE-MIT), at your option. Artwork, fonts, sound effects, and music bundled under `Sources/PumkinRaidApp/Resources` are subject to the terms documented in [Asset Provenance](docs/AssetProvenance.md) and [NOTICE.md](NOTICE.md).
