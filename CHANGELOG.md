# Changelog

## [0.0.9] - 2026-12-30

Everything since the v0.0.5 tag. Versions 0.0.6, 0.0.7 and 0.0.8 were merged
but never tagged.

- **A damaged save no longer crashes the game.** Daily progress with an
  impossible streak stopped the game when the next daily raid was finished.
- **A challenge code made of nested brackets no longer crashes the game.** The
  fuzzer found it. Saved files are read the same careful way.
- **A native Linux game**, with deb, rpm and Arch packages, a man page and
  Bash completion.
- **Three worlds.** Pumkin Raid, Snowman Dodge and Ugly Duckling, each with its
  own art and sound.
- **The browser game keeps playing without its pictures.** One that failed to
  load used to stop the drawing loop.

### Added

- Linux game on SDL2: Classic, Zen and Arcade modes, leaderboards, game
  controllers, high resolution screens, and `--help` and `--version`.
- 120 FPS rendering, Core Haptics, adaptive audio, loadouts and replay
  verification on Apple devices.
- A player guide next to the browser game.
- Checks in CI: links, versions, dependency baseline, Swift advisories, fuzz
  corpus replay, README install commands, reproducible archive and Debian
  package, development container, and every image against its source.
- CodeQL analysis of the Swift, JavaScript and workflow code.
- Policies, a migration guide, four decision records, one plan for the whole
  family, and an SPDX bill of materials with each release.

### Changed

- The engine is SwiftCoreGames 0.0.23, formerly GameEngineLib. The SwiftCore
  packages stay in the 0.0.x series.
- Pictures of the browser game and the README are served from cloudcdn.pro.
- Packaging lives in `pkg/`, and packages read the version from this file.
- The README follows the portfolio template.

### Fixed

- `Package.resolved` named SwiftCore 0.2.0, a stray tag on older code.
- The browser game asked for slice and combo sounds that were not deployed.
- `docs/Architecture.md` and `docs/ARCHITECTURE.md` differed only by case, so
  one overwrote the other on a Mac. They are now one page.
- Container images are pinned by digest.

## [0.0.5] - 2026-12-13

- The Daily Haunt uses the same seed in the app and the browser.
- The browser game reuses its JavaScript callbacks.

## [0.0.4] - 2026-12-13

Merged, never tagged. There is no 0.0.3.

- L3 repository baseline: licences, fuzz tests, Scorecard and release workflows.
- Vite 7.3.7 in the browser build.

## [0.0.2] - 2026-10-13

### Added

- Add automated HTML5 build artifact upload (`pumkin-raid-web`) to CI pipeline.
- Add automated GitHub Pages deployment for the HTML5 WebAssembly game release.
- Build Web with relative asset base (`--base ./`) for cross-host portability.

## [0.0.1] - 2026-10-13

- Introduce source-derived pumpkin/candy and skull/peppermint control artwork,
  register the owned Creepsville and Gapstown display fonts with Dynamic Type,
  enlarge the semantic type scale, and replace fixed game-over coordinates with
  a centered, scroll-safe responsive composition.
- Increase semantic type sizes, rebuild controls with responsive pumpkin and sweet
  artwork, tightly center the original painted moon arrow, and reproduce the owned
  settings PSD's paired white/red skull toggles.
- Replace the flattened duplicate game-over scoreboard with separate owned backdrop
  and empty-panel layers; use original normal/pressed artwork for arrows and asset-led
  primary, secondary, Guide, mode, and replay controls.
- Unify typography, spacing, radii, and primary/secondary controls; reserve a
  collision-free portrait launch zone, add a dedicated landscape composition,
  and wrap mode actions responsively on compact screens.
- Replace the legacy text-baked splash with an owned text-free source-art export,
  responsive code-native branding, a centered moon action, and a compact Guide control.
- Add deterministic UTC daily streaks, best-score tracking, duplicate-safe rewards,
  replay-backed friend challenge codes, and same-seed challenge launches.
- Make ghost, trail, and aura cosmetics visible in play; add pumpkin fragments,
  mode atmosphere, impact flashes, combo haptics, and reduced-motion alternatives.
- Replace passive onboarding with an interactive move, dash, and shriek tutorial that
  adapts to touch, pointer, keyboard, and focus-driven Apple TV input.
- Upgrade HTML5 to all five modes, production sprites and audio, persistent best scores,
  responsive HUD styling, reduced-motion support, and asserted keyboard/pointer movement.
- Pin licensed exports with SHA-256 provenance and enforce a 3 MiB browser asset budget.
- Add a four-step first-run tutorial and persistent completion state.
- Add accessible control settings, pause lifecycle, adaptive audio, and frame telemetry.
- Add player levels, missions, cosmetic unlocks, per-mode local boards, and assisted runs.
- Add optional Game Center leaderboards and achievements with replay digest context.
- Add versioned save envelopes, legacy migration, and corrupt-save recovery.
- Add a privacy manifest and core interface translations for nine languages.
- Add iOS and tvOS SDK compilation gates plus strict formatting and coverage in CI.
- Add an optimized Swift 6.3.3 WebAssembly/Vite release and Chromium input smoke test.
- Bound transient SpriteKit effects and audio voices, and document runtime budgets.
- Add packaged-resource tests and a nine-language key-parity gate.
- Exercise Wasm load, start, keyboard, and pointer paths in Chromium, Firefox, and WebKit.
- Add generated iOS/iPadOS, tvOS, and macOS app targets with release entitlements.
- Upgrade and audit the web toolchain to maintain a zero-known-vulnerability lockfile.
- Enforce 100% function and line unit coverage for engine and application services.
