<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# Architecture

PumkinRaidApp holds three games with one set of rules. The rules are pure
functions of a seed and an input; everything that draws, plays sound or reads a
device sits around them.

```mermaid
flowchart LR
  accTitle: One set of rules, three hosts
  accDescr: The Apple, browser and Linux hosts each send player input to SwiftCoreGames and draw the state it returns. The Apple host also uses SwiftCoreWave for sound and stores versioned saves. SwiftCoreGames takes its random numbers and digests from SwiftCore.
  apple["Apple host: SwiftUI, SpriteKit"] -- "input" --> games["SwiftCoreGames: rules"]
  web["Browser host: WebAssembly, Canvas"] -- "input" --> games
  linux["Linux host: SDL2"] -- "input" --> games
  games -- "state, events" --> apple
  games -- "state, events" --> web
  games -- "state, events" --> linux
  games --> core["SwiftCore: random numbers, digests"]
  apple --> wave["SwiftCoreWave: audio"]
```

**Figure 1.** Every host sends input to the same rules and draws what they
return.

Terms: a *host* is the program for one platform; the *state* is everything that
is on the field at one tick (1/60 s); an *event* is something to show or play,
such as a slice.

## Hosts

| Host | Sources | Draws with | Built by |
| :--- | :--- | :--- | :--- |
| macOS, iOS, iPadOS, tvOS | `Sources/PumkinRaidApp` | SwiftUI around SpriteKit | `swift.yml` |
| Browser | `Platforms/Web` | Canvas, through JavaScriptKit | `swift.yml`, which also deploys it |
| Linux | `Platforms/Linux` | SDL2, through a local module map | `ci.yml`, `linux-release.yml` |

Coordinates are normalised at the engine boundary, so difficulty is the same on
a phone, a television and a browser window. The browser loads its pictures from
cloudcdn.pro and draws plain shapes when one is missing.

## What is stored

Settings, scores and daily progress are stored on the device in a versioned
envelope (`VersionedSave.swift`). A save from a newer schema is ignored, and
values outside the game's limits are brought back inside them.

## Known limits

- `Platforms/Linux/Sources/PumkinRaidLinux/main.swift`, `GameScene.swift`,
  `Screens.swift` and the browser's `main.swift` are longer than 500 lines. The
  plan has the item that splits them.
- The Apple tests need a Mac with Xcode. On Linux, CI builds the Linux game and
  replays the fuzz corpus.

## Decisions

Each one is recorded in [`docs/adr/`](adr/).
