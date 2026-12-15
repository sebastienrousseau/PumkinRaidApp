# PumkinRaid for Linux (Native Swift + SDL2)

Native Linux frontend sharing the exact deterministic `GameEngineLib` + `SwiftCore`
simulation with Apple and Web releases. Zero third-party Swift Package dependencies —
links directly against system `SDL2` via a minimal local `CSDL2` module map.

## Controls

- **Mouse drag / left button:** steer & slice pumpkins
- **Arrow keys / WASD:** move the ghost
- **Space:** shriek (area clear)
- **P:** pause / resume
- **Tab:** cycle game mode
- **R:** restart run
- **Esc:** quit

## Prerequisites

- **Debian / Ubuntu:** `sudo apt-get install libsdl2-dev pkg-config`
- **Fedora / RHEL:** `sudo dnf install SDL2-devel pkgconf-pkg-config`
- **Arch Linux / CachyOS:** `sudo pacman -S sdl2 pkgconf`

## Build & Run

```bash
cd Platforms/Linux
swift build -c release --static-swift-stdlib
.build/release/pumkin-raid
```

## Packaging

- **Debian (`.deb`):** `./Scripts/build-deb.sh <version> amd64 .build/release/pumkin-raid dist`
- **Fedora / RPM (`.rpm`):** `./Scripts/build-rpm.sh <version> .build/release/pumkin-raid dist`
- **Arch / CachyOS (`.pkg.tar.zst`):** `./Scripts/build-arch.sh <version> .build/release/pumkin-raid dist`

All three packages are also built automatically by `.github/workflows/linux-release.yml`.
