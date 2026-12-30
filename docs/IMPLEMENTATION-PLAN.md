<!-- SPDX-FileCopyrightText: 2026 Sebastien Rousseau -->
<!-- SPDX-License-Identifier: Apache-2.0 OR MIT -->

# PumkinRaidApp - Plan

**The rules engine is sound and its checks are now real; device measurements,
three oversized source files and a first release through the new pipeline stand
between the family and 10.**

This plan covers the game and the three Swift packages it is built from. They
were audited on 2026-12-30 against the L3 tier of the portfolio standard and
`REPO-STANDARD.md`. The scores describe the four branches prepared that day,
which are not merged yet. The engineering average is 6.6, so the gap to 10 is
3.4. There was no earlier plan to compare with.

| Field | Value |
| --- | --- |
| Status | Draft |
| As of | 2026-12-30 |
| Baseline | `sebastienrousseau/PumkinRaidApp` at `e3680a1`, release 0.0.5 |
| Family | PumkinRaidApp (lead), SwiftCore, SwiftCoreGames, SwiftCoreWave |
| Owner | Sebastien Rousseau |
| Next review | 2027-01-29 |
| Plan version | 1 (history in section 14) |
| View | <https://claude.ai/artifact/5kTGqmpv6ALr3wrurC2VLd> |

**Key Figures:**

| Figure | Value | Source |
| --- | --- | --- |
| Engineering average | 6.6 / 10 | Section 5, scored 2026-12-30 |
| Library tests | 146 pass | 18, 83 and 45; stand-in test runner on a Mac without Xcode, 2026-12-30 |
| Mutated fuzz inputs without a crash | 82,151 | Three libraries, random mutation of the committed corpora, 2026-12-30 |
| Third-party Swift packages in the Apple and Linux games | 0 | Both `Package.resolved` files |

**Engineering Scorecard:**

| Category | Score | Gap to 10 |
| --- | --- | --- |
| Architecture and Features | 7 | 3 |
| Performance and Resources | 6 | 4 |
| Security and Supply Chain | 7 | 3 |
| Verification and Reliability | 7 | 3 |
| Product, DX and Observability | 6 | 4 |
| **Average** | **6.6** | |

Scored by Claude on 2026-12-30 from the evidence below; not re-scored by the
maintainer.

## 1. Status

### Status on 2026-12-30

Four release branches are prepared and none is merged. They add the L3 checks,
fix one crash in the game, fix missing sounds in the browser, and move the
images to cloudcdn.pro. The libraries have to be released before the game can
require their new versions.

| Measure | Value | How It Was Measured |
| --- | --- | --- |
| Release | PumkinRaidApp v0.0.5, SwiftCore v0.0.5, SwiftCoreGames v0.0.23, SwiftCoreWave v0.0.8 | `gh release list` |
| Default branch CI | Green in all four | `gh run list --branch main` |
| Open alerts | 0 Dependabot and 0 secret scanning; code scanning holds Scorecard results only | `gh api .../alerts?state=open` |
| Open issues and PRs | 0 issues; SwiftCore #7 and #14 | `gh issue list`, `gh pr list` |
| OpenSSF Scorecard | 6.5, 6.3, 5.6 and 5.9 | api.securityscorecards.dev, 2026-12-28 and 2026-12-29 |
| Coverage | 100% of functions and lines in SwiftCore and SwiftCoreGames; 94% of functions and 91% of lines in SwiftCoreWave | Stand-in test runner, 2026-12-30 |

| Item | State | Evidence | What Is Left |
| --- | --- | --- | --- |
| P0.1 Release the Four Branches | Next | Branches `feat/v0.0.9`, `feat/v0.0.6`, `feat/v0.0.24`, `feat/v0.0.9` prepared | Commit, CI, merge, tag |
| P0.2 Make the Gates Required | Blocked | Only two checks are required, in PumkinRaidApp | Decision D2 |
| P0.3 Clear Stray Versions | Partial | SwiftCoreGames asks for SwiftCore 0.0.5 up to 0.1.0 | The draft `v0.1.0` (D3); SwiftCore `v0.2.0` stays for now (D11) |
| P1.1 Split the Oversized Files | Open | Line counts in section 6 | The whole item |
| P1.2 Measure Performance | Open | `docs/Performance.md` holds budgets, no measurements | The whole item |
| P1.3 Publish the Library References | Blocked | DocC artifacts are built in CI | Decision D4 |
| P1.4 Shorten the Reader in SwiftCoreWave | Open | `readChunkedSamples` is over 60 lines | The whole item |
| P1.5 Share the Check Scripts | Open | The same scripts exist in four repositories | The whole item |
| P2.1 Verify Shared Scores With Replays | Open | `ReplayVerifier` exists; the game does not use a server | The whole item |

**Next:** SwiftCore 0.0.6, then SwiftCoreGames 0.0.24 and SwiftCoreWave 0.0.9,
then PumkinRaidApp 0.0.9.

### Earlier Status

- 2026-12-13: L3 baseline files adopted in the four repositories.

## 2. Decisions

### Open

| ID | Question | Options | Recommendation | Blocks |
| --- | --- | --- | --- | --- |
| D1 | Who reviews changes besides the owner? | A second maintainer; nobody | A second maintainer: three Scorecard checks stay at 0 without one | None |
| D2 | Which CI jobs become required checks on `main`? | All jobs of `ci.yml` and `docs-and-hygiene.yml`; only today's two | All of them, after each has been green once | P0.2 |
| D3 | Delete the draft release `v0.1.0` in SwiftCoreWave? | Delete; keep | Delete: nobody can use a draft, and its number is out of order | P0.3 |
| D4 | Publish the three library references on Cloudflare Workers? | Add the repositories to `workers/project-sites.json`; leave them as CI artifacts | Add them | P1.3 |
| D5 | Merge SwiftCore #7 (`Geometry2D` helpers)? | Merge into the next version; close | Close unless SwiftCoreGames needs it: nothing uses it today | None |

### Made

| ID | Decision | Date | Effect on the Plan |
| --- | --- | --- | --- |
| D6 | One deterministic rules engine for every platform ([docs/adr/0002](adr/0002-deterministic-simulation.md)) | 2026-08-03 | Makes P2.1 possible |
| D7 | A native Linux game on SDL2, without a static build ([docs/adr/0003](adr/0003-native-linux-game.md)) | 2026-12-15 | Caps C4 below 10 |
| D8 | Images come from cloudcdn.pro ([docs/adr/0004](adr/0004-images-from-cloudcdn.md)) | 2026-12-30 | Part of P0.1 |
| D9 | Checks are in-house scripts, not new tools ([docs/adr/0005](adr/0005-check-with-in-house-scripts.md)) | 2026-12-30 | Adds P1.5 |
| D11 | The SwiftCore tag `v0.2.0` stays for now ([docs/adr/0006](adr/0006-keep-swiftcore-0-2-0.md)) | 2026-12-30 | SwiftCoreGames asks for 0.0.5 up to 0.1.0, so the family no longer picks it; F6 stays open for other users |
| D12 | The owner holds the rights to the artwork served from cloudcdn.pro ([docs/adr/0004](adr/0004-images-from-cloudcdn.md)) | 2026-12-30 | Clears the review `NOTICE.md` asks for, for these pictures |
| D10 | The family targets L3 ([docs/adr/0001](adr/0001-adopt-l3-standards.md)) | 2026-12-13 | Sets the bars in section 5 |

## 3. Snapshot

**What it does.** Pumkin Raid is an arcade slicing game for Apple devices, Linux
and the browser. A host sends input to SwiftCoreGames and draws the state it
returns. The same rules version, seed and inputs give the same run on every
platform, which ADR 0002 fixes.

**Stack.** Swift 6.2 or later; about 9,700 lines in the three hosts and 850
lines of tests; three first-party Swift packages; JavaScriptKit and Vite for the
browser build only; five decision records.

**Family.**

- PumkinRaidApp: the game, 0.0.5.
- SwiftCore: clocks, random numbers, digests and versioned storage, 0.0.5.
- SwiftCoreGames: the rules engine, 0.0.23.
- SwiftCoreWave: audio parsing and waveforms, 0.0.8.

**The plan.** This is the first plan of the family.

### Drift Between the Plan and the Code

| Plan Says | Code or Repository Says | Action |
| --- | --- | --- |
| No earlier plan | ADR 0001 claimed L3 while API, fuzz replay, link and install checks were missing | Resolved on the prepared branches (P0.1) |

## 4. Commercial Lens

| Pillar | Answer |
| --- | --- |
| What | A short-session arcade game; the libraries are open source, and theme packs are the paid part `Documentation/MONETIZATION-AND-THEMES.md` describes |
| Why us | Original artwork owned by the maintainer, and one engine for every platform |
| Why now | swift.org ships an official WebAssembly SDK, so the browser game needs no fork of the compiler |
| Why this investment | The release and the measurements come first; new features wait until the game can be signed and sold |
| Expected returns | None yet: there is no App Store record and no signing. Success is a signed release and its first sales |

**Not in scope commercially:** advertising, tracking and paid ways to score
higher.

### The 2027 Horizon

- **Swift outside Apple platforms.** CI builds the same engine for Linux and
  WebAssembly, so a new host costs drawing code only.

### Competitors

No download or revenue figure was looked up, so none is given.

| Tool | Adoption | Best At | Where PumkinRaidApp Stands |
| --- | --- | --- | --- |
| Fruit Ninja | Not measured | The slicing game people compare others with | Smaller; adds a ghost to steer and runs that can be replayed |

**Table stakes PumkinRaidApp lacks:** a store listing and signed downloads.

**Advantages PumkinRaidApp can own:** the same run, verifiable, on every
platform.

### Research Baseline

| Work | Idea | Use in PumkinRaidApp | Mark |
| --- | --- | --- | --- |
| No paper was reviewed for this plan | None | No new code | Cut |

## 5. Scored Audit

### Engineering Scorecard

| Category | Score | Primary Bottleneck | Key Unlock to 10 |
| --- | --- | --- | --- |
| Architecture and Features | 7/10 | One Linux source file holds 3,800 lines | Split the files, P1.1 |
| Performance and Resources | 6/10 | Budgets without measurements | Measure on devices, P1.2 |
| Security and Supply Chain | 7/10 | No release has used the new pipeline | Release the branches, P0.1 |
| Verification and Reliability | 7/10 | Most checks are not required to merge | Required checks, P0.2 |
| Product, DX and Observability | 6/10 | No signed build a player can install on a Mac or iPhone | Release, then signing (`docs/Release.md`), P0.1 |

#### Architecture and Features: 7 to 10

**Strong.** The rules hold no drawing code and run on three hosts
(`docs/ARCHITECTURE.md`). Saves and challenge codes are versioned.

**Blockers.**

- Four host files are longer than 500 lines (F1).
- The engine's two main files are too (F2).
- The SwiftCoreWave reader is longer than 60 lines (F3).

**Plan blind spots.** None; first plan.

**The 10/10 bar.** 1. No source file over 500 lines and no function over 60.
2. No function over cyclomatic complexity 10. **Gate:** a size check in
`docs-and-hygiene.yml`.

#### Performance and Resources: 6 to 10

**Strong.** Effects, voices and catch-up ticks are bounded, and the browser
assets stay under 3 MiB (`Scripts/validate-assets.sh`).

**Blockers.**

- No frame time has been recorded on any device (F4).

**Plan blind spots.** None; first plan.

**The 10/10 bar.** 1. Recorded frame times on the oldest supported device of
each kind. 2. An engine benchmark that fails when a tick gets slower.
**Gate:** the benchmark job.

#### Security and Supply Chain: 7 to 10

**Strong.** The game has no third-party runtime package. Actions and images are
pinned. A release verifies its tag and carries a bill of materials and
provenance.

**Blockers.**

- The pipeline has not run for a real tag (F5).
- A stray tag offers older code under a higher number (F6).

**Plan blind spots.** None; first plan.

**The 10/10 bar.** 1. Two releases through the pipeline. 2. No stray tag.
3. Scorecard 9 or more. **Gate:** `release.yml` and `scorecard.yml`.

#### Verification and Reliability: 7 to 10

**Strong.** Both parsers of untrusted data are fuzzed, and the corpus is
replayed on every change. It found a crash in daily progress, now fixed.

**Blockers.**

- Checks can fail without stopping a merge (F7).
- Scores that players share are not verified (F8).

**Plan blind spots.** None; first plan.

**The 10/10 bar.** 1. Every job required. 2. Every shared score replayed.
**Gate:** branch protection.

#### Product, DX and Observability: 6 to 10

**Strong.** The browser game needs no install and has a player guide. Every
check has a `make` target.

**Blockers.**

- The library references are built but not published (F9).
- The check scripts are copied in four repositories (F10).

**Plan blind spots.** None; first plan.

**The 10/10 bar.** 1. A signed app. 2. Published references. 3. One source for
the scripts. **Gate:** `docs.yml` in each library.

### Repository Standard

| # | Category | Score | Evidence | Gate That Holds It |
| --- | --- | --- | --- | --- |
| C1 | Identity and README | 8 | README on the template, install commands run in CI | `docs-and-hygiene.yml`, `ci.yml` |
| C2 | Documentation | 7 | ADRs, policies, migration guide; library references not published | `docs-and-hygiene.yml` |
| C3 | Build and Install UX | 7 | Real `make` targets and `install`; man page and completion generated | `ci.yml` |
| C4 | Releases and Pre-built Binaries | 6 | Pipeline ready but unused; no static or signed Apple build | `release.yml` |
| C5 | Packaging and Distribution | 6 | deb, rpm and Arch packages installed in CI; in no distribution | `linux-release.yml` |
| C6 | Quality Gates in CI | 7 | Toolchain matrix, coverage, API check, corpus; most not required | `ci.yml` |
| C7 | Supply Chain and Security | 6 | Scorecard between 5.6 and 6.5; provenance prepared | `scorecard.yml` |
| C8 | Community and Governance | 7 | Issue forms, contribution guide, devcontainer in CI; one maintainer | `ci.yml` |
| | **Average** | **6.8** | | |

### Score History

| Date | Engineering | Repository | Change and Reason |
| --- | --- | --- | --- |
| 2026-12-30 | 6.6 | 6.8 | First audit |

### Ceilings Code Cannot Lift

| Item | Today | Ceiling Now | What Lifts It |
| --- | --- | --- | --- |
| Scorecard Code-Review and Contributors | 0 | 0 with one maintainer | A second maintainer (D1) |
| Scorecard Maintained | 0 in the libraries | 0 until each repository is 90 days old | Time |
| Scorecard overall, target 9 | 5.6 to 6.5 | Below 9 with one maintainer | D1, D2 and signed releases |
| Fully static Linux program | Swift runtime static, SDL2 shared | The same | Nothing planned: SDL2 loads drivers while it runs (ADR 0003) |
| Signed Apple builds | None | None | An Apple distribution team |

## 6. Findings

| ID | Severity | Category | Finding | Evidence | Provenance | Fixed By |
| --- | --- | --- | --- | --- | --- | --- |
| F1 | Medium | Architecture and Features | Four host files are over 500 lines | `wc -l`: Linux `main.swift` 3,800, `GameScene.swift` 1,217, `Screens.swift` 1,149, browser `main.swift` 800 | Verified | P1.1 |
| F2 | Medium | Architecture and Features | The engine's `step` and `slice` functions and their files are over the limits | `GameSimulation.swift`, `SliceEngine.swift` | Read | P1.1 |
| F3 | Low | Architecture and Features | `readChunkedSamples` is over 60 lines | SwiftCoreWave | Read | P1.4 |
| F4 | Medium | Performance and Resources | No frame time is recorded on a device | `docs/Performance.md` | Read | P1.2 |
| F5 | High | Security and Supply Chain | The release pipeline has never run for a tag | `gh release list` | Verified | P0.1 |
| F6 | High | Security and Supply Chain | SwiftCore `v0.2.0` is the same commit as `v0.0.4`, and `from:` resolved to it | Old `Package.resolved` | Verified | P0.3 |
| F7 | High | Verification and Reliability | The libraries have no required check | `gh api .../branches/main/protection` answers 404 | Verified | P0.2 |
| F8 | Low | Verification and Reliability | A shared score is not replayed before it is shown | `RaidChallenge.swift` carries a digest only | Read | P2.1 |
| F9 | Medium | Product, DX and Observability | The library references have no public address | `docs.yml` ends at an artifact | Read | P1.3 |
| F10 | Low | Product, DX and Observability | The same check scripts live in four repositories | `Scripts/` | Verified | P1.5 |
| F11 | High | Verification and Reliability | Damaged daily progress crashed the game | `fuzz/corpus/daily-first-day.json` trapped before the fix and passes after it | Verified | P0.1 |
| F12 | Medium | Product, DX and Observability | The browser game asked for sounds that were not deployed | `assets/slice.wav` answered 404 on 2026-12-30 | Verified | P0.1 |

## 7. The Plan

Every item is Added, because this is the first plan.

### P0: Critical Fixes and Live Obligations (the prepared releases)

| Item | Mark | State | Change | Done When |
| --- | --- | --- | --- | --- |
| P0.1 Release the Four Branches | Added | Next | Merge and tag, libraries first | Four signed releases carry packages, checksums and provenance |
| P0.2 Make the Gates Required | Added | Blocked | Branch protection in four repositories; needs D2 | `gh api .../protection` lists the jobs |
| P0.3 Clear Stray Versions | Added | Partial | Stop picking SwiftCore `v0.2.0`; delete the draft, which needs D3 | SwiftCoreGames resolves 0.0.5 or later, and `gh release list` shows no draft |

### P1: Core Architecture and Performance (the releases after)

| Item | Mark | State | Change | Done When |
| --- | --- | --- | --- | --- |
| P1.1 Split the Oversized Files | Added | Open | Move code by concern, behaviour unchanged | No file over 500 lines, no function over 60 |
| P1.2 Measure Performance | Added | Open | Device runs and an engine benchmark | `docs/Performance.md` holds dated numbers |
| P1.3 Publish the Library References | Added | Blocked | Serve each DocC build; needs D4 | The three addresses answer 200 |
| P1.4 Shorten the Reader in SwiftCoreWave | Added | Open | Extract the loop's steps | The function is under 60 lines |
| P1.5 Share the Check Scripts | Added | Open | One source, copies verified in CI | A changed copy fails CI |

### P2: Differentiators Backed by Research (later)

| Item | Mark | State | Change | Done When |
| --- | --- | --- | --- | --- |
| P2.1 Verify Shared Scores With Replays | Added | Open | Challenge codes carry the inputs | A forged score is refused |

### Item Detail

#### P0.1. Release the Four Branches

- **Problem:** F5, F11 and F12.
- **Change:** merge and tag SwiftCore, SwiftCoreGames, SwiftCoreWave and
  PumkinRaidApp, in that order.
- **Files:** `CHANGELOG.md`, `.github/workflows/release.yml` in each.
- **Interface:** none beyond each changelog.
- **Test first:** `Scripts/verify-tag.sh` fails for an unsigned tag.
- **Done when:** `gh attestation verify` passes for a file of each release.
- **Gate:** `release.yml`.
- **Breaking:** none.
- **Rollback:** publish the next version; tags are not moved.
- **Effort:** S · **Depends on:** none · **Owner:** Sebastien Rousseau

#### P0.2. Make the Gates Required

- **Problem:** F7.
- **Change:** require the jobs of `ci.yml` and `docs-and-hygiene.yml`.
- **Files:** none; repository settings.
- **Interface:** none.
- **Test first:** today a pull request with a failing job can be merged.
- **Done when:** `gh api repos/sebastienrousseau/<repo>/branches/main/protection`
  lists them.
- **Gate:** branch protection.
- **Breaking:** none.
- **Rollback:** remove the requirement.
- **Effort:** S · **Depends on:** P0.1, D2 · **Owner:** Sebastien Rousseau

#### P0.3. Clear Stray Versions

- **Problem:** F6.
- **Change:** SwiftCoreGames asks for SwiftCore 0.0.5 up to 0.1.0, so it can
  no longer pick `v0.2.0`. Delete the SwiftCoreWave draft `v0.1.0` (D3). The
  SwiftCore tag stays for now (D11).
- **Files:** `Package.swift` in SwiftCoreGames.
- **Interface:** none.
- **Test first:** `swift package resolve` with the old range picked 0.2.0.
- **Done when:** it picks 0.0.5 or later, and `gh release list` for
  SwiftCoreWave shows no draft.
- **Gate:** the version check stops a new stray tag.
- **Breaking:** none. Another project with an open range still gets 0.2.0; the
  migration guide says which range to use.
- **Rollback:** restore the old range.
- **Effort:** S · **Depends on:** D3 · **Owner:** Sebastien Rousseau

#### P1.1. Split the Oversized Files

- **Problem:** F1 and F2.
- **Change:** move drawing, input and state into their own files.
- **Files:** `Platforms/Linux/Sources/PumkinRaidLinux/main.swift`,
  `Sources/PumkinRaidApp/GameScene.swift`, `Sources/PumkinRaidApp/UI/Screens.swift`,
  `Platforms/Web/Sources/PumkinRaidWeb/main.swift`, and `GameSimulation.swift` and
  `SliceEngine.swift` in SwiftCoreGames.
- **Interface:** none.
- **Test first:** a size check with today's files as its baseline.
- **Done when:** the baseline is empty.
- **Gate:** the size check in `docs-and-hygiene.yml`.
- **Breaking:** none; replay digests must not change.
- **Rollback:** revert the commit.
- **Effort:** L · **Depends on:** P0.1 · **Owner:** Sebastien Rousseau

#### P1.2. Measure Performance

- **Problem:** F4.
- **Change:** record frame times on the oldest supported devices, and time a
  simulation tick in CI.
- **Files:** `docs/Performance.md`, a benchmark in SwiftCoreGames.
- **Interface:** none.
- **Test first:** `docs/Performance.md` has no dated result today.
- **Done when:** it has one per device, and the benchmark runs in CI.
- **Gate:** the benchmark job.
- **Breaking:** none.
- **Rollback:** remove the job.
- **Effort:** M · **Depends on:** P0.1 · **Owner:** Sebastien Rousseau

#### P1.3. Publish the Library References

- **Problem:** F9.
- **Change:** list the three repositories in `workers/project-sites.json` of the
  main site.
- **Files:** that file, in `sebastienrousseau.github.io`.
- **Interface:** three new addresses.
- **Test first:** the addresses answer 404 today.
- **Done when:** they answer 200.
- **Gate:** that repository's project-sites workflow.
- **Breaking:** none.
- **Rollback:** remove the entries.
- **Effort:** S · **Depends on:** P0.1, D4 · **Owner:** Sebastien Rousseau

#### P1.4. Shorten the Reader in SwiftCoreWave

- **Problem:** F3.
- **Change:** extract the conversion and progress steps of `readChunkedSamples`.
- **Files:** `Sources/SwiftCoreWave/WaveAudioSession.swift`.
- **Interface:** none.
- **Test first:** tests for a cancelled and a truncated file, which are not
  covered today.
- **Done when:** the function is under 60 lines and coverage has not dropped.
- **Gate:** `make coverage`.
- **Breaking:** none.
- **Rollback:** revert the commit.
- **Effort:** S · **Depends on:** P0.1 · **Owner:** Sebastien Rousseau

#### P1.5. Share the Check Scripts

- **Problem:** F10.
- **Change:** keep one source and compare each repository's copy with it.
- **Files:** `Scripts/` in the four repositories.
- **Interface:** none.
- **Test first:** a changed copy passes CI today.
- **Done when:** it fails.
- **Gate:** `docs-and-hygiene.yml`.
- **Breaking:** none.
- **Rollback:** remove the comparison.
- **Effort:** M · **Depends on:** P0.1 · **Owner:** Sebastien Rousseau

#### P2.1. Verify Shared Scores With Replays

- **Problem:** F8.
- **Change:** put the recorded inputs in the challenge code and run
  `ReplayVerifier` before showing the score.
- **Files:** `Sources/PumkinRaidApp/RaidChallenge.swift`,
  `Sources/PumkinRaidApp/ReplayVerification.swift`.
- **Interface:** a second version of the challenge code.
- **Test first:** a code with a raised score opens today.
- **Done when:** it is refused.
- **Gate:** the unit tests and the fuzz corpus.
- **Breaking:** older games cannot open the new codes.
- **Rollback:** write the old format again.
- **Effort:** M · **Depends on:** P0.1 · **Owner:** Sebastien Rousseau

### Release Map

| Release | Phase | Items | Breaking | Categories Lifted | Target |
| --- | --- | --- | --- | --- | --- |
| PumkinRaidApp 0.0.9 and the libraries | P0 | P0.1, P0.2, P0.3 | No | Security and Supply Chain, Verification and Reliability | next |
| PumkinRaidApp 0.0.10 and the libraries | P1 | P1.1, P1.2, P1.3, P1.4, P1.5 | No | Architecture and Features, Performance and Resources | 2027-02 |
| PumkinRaidApp 0.0.11 | P2 | P2.1 | Challenge codes | Verification and Reliability | 2027-03 |

**This week:** release SwiftCore 0.0.6, then the two libraries that need it.

## 8. Risks and Trade-offs

| Risk or Trade-off | Likelihood | Impact | Mitigation | Trigger to Act |
| --- | --- | --- | --- | --- |
| cloudcdn.pro is unreachable | Low | Low | The game draws plain shapes; a browser test proves it | `make images` fails |
| A split changes the rules by accident | Medium | High | Replay digests are compared before and after | A digest differs |
| Rights to the artwork are questioned | Low | High | `NOTICE.md` asks for a review before each publication | A store submission |
| One maintainer | High | Medium | Every check runs without them; D1 | A release waits a month |

## 9. Not to Build

- **Cut** a musl build of the Linux game: SDL2 loads drivers while it runs.
- **Cut** Homebrew and Nix packages: the Mac app is not signed, and nobody has
  asked for Nix.
- **Cut** an API reference for the app: nothing imports it.

**Unchanged and still out of scope:** advertising, accounts, a score server.

## 10. Definition of Done

The plan is complete when:

- every Engineering Scorecard category and every Repository Standard category
  meets its 10/10 bar on the default branch;
- every bar's gate is a required status check;
- the last two releases kept every category (no waivers);
- every claim in the README and docs points to the test or benchmark that
  proves it;
- the ceilings in section 5 are lifted or still recorded with their reason.

## 11. Method and Evidence

- **Read:** the four repositories, their workflows, releases and alerts, at
  `e3680a1`, `4ae1f9e`, `44017f1` and `8c0aa1d` on 2026-12-30.
- **Not done:** no Xcode was available, so XCTest, DocC, the Apple builds, the
  WebAssembly build, the Linux packages, the development container, CodeQL and
  the release workflow have not run on the prepared branches. CI runs them.

| Command | Result | Date |
| --- | --- | --- |
| `make fuzz-replay` | Pass in the four repositories (12, 12, 18 and 13 inputs) | 2026-12-30 |
| `make hygiene`, `make advisories`, `make lint-markdown` | Pass in the four repositories | 2026-12-30 |
| `make install-check` in the libraries | Pass | 2026-12-30 |

## 12. Family Members

| Repository | Role | Latest Release | Plan Coverage |
| --- | --- | --- | --- |
| `sebastienrousseau/PumkinRaidApp` | Lead: the game | v0.0.5 | This plan |
| `sebastienrousseau/SwiftCore` | Building blocks | v0.0.5 | This plan |
| `sebastienrousseau/SwiftCoreGames` | Rules engine | v0.0.23 | This plan |
| `sebastienrousseau/SwiftCoreWave` | Audio | v0.0.8 | This plan |

## 13. Sources

Repository facts were read on 2026-12-30 with git, gh and the Swift tools.

- Verified: OpenSSF Scorecard results,
  <https://api.securityscorecards.dev/projects/github.com/sebastienrousseau/PumkinRaidApp>
- Unverified: adoption figures for competing games; none was looked up.

## 14. Plan History

| Plan Version | Date | Change |
| --- | --- | --- |
| 1 | 2026-12-30 | First plan, from the audit of the four repositories |
