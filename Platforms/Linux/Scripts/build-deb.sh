#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:-0.0.6}"
ARCH="${2:-amd64}"
BINARY="${3:-.build/release/pumkin-raid}"
OUT_DIR="${4:-dist}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
REPO_DIR="$(cd "$ROOT_DIR/../.." && pwd)"
ICON="$REPO_DIR/Sources/PumkinRaidApp/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
RESOURCES="$REPO_DIR/Sources/PumkinRaidApp/Resources"
DESKTOP="$ROOT_DIR/Packaging/pumkin-raid.desktop"

PKG_ROOT="$(mktemp -d)"
trap 'rm -rf "$PKG_ROOT"' EXIT

mkdir -p "$PKG_ROOT/DEBIAN" \
  "$PKG_ROOT/usr/bin" \
  "$PKG_ROOT/usr/share/applications" \
  "$PKG_ROOT/usr/share/icons/hicolor/256x256/apps" \
  "$PKG_ROOT/usr/share/pumkin-raid/Resources" \
  "$OUT_DIR"

install -m755 "$BINARY" "$PKG_ROOT/usr/bin/pumkin-raid"
install -m644 "$DESKTOP" "$PKG_ROOT/usr/share/applications/pumkin-raid.desktop"
install -m644 "$ICON" "$PKG_ROOT/usr/share/icons/hicolor/256x256/apps/pumkin-raid.png"
cp -a "$RESOURCES/Images" "$PKG_ROOT/usr/share/pumkin-raid/Resources/"
cp -a "$RESOURCES/Audio" "$PKG_ROOT/usr/share/pumkin-raid/Resources/"
cp -a "$RESOURCES/Fonts" "$PKG_ROOT/usr/share/pumkin-raid/Resources/"

cat > "$PKG_ROOT/DEBIAN/control" <<EOF
Package: pumkin-raid
Version: ${VERSION}
Section: games
Priority: optional
Architecture: ${ARCH}
Depends: libsdl2-2.0-0, libsdl2-image-2.0-0, libsdl2-ttf-2.0-0, libsdl2-mixer-2.0-0
Maintainer: Sebastien Rousseau <sebastienrousseau@users.noreply.github.com>
Description: Fast-paced deterministic arcade slicing game powered by Swift and SDL2
 Native Linux build of PumkinRaid sharing the deterministic GameEngineLib
 simulation with Apple and Web releases.
EOF

dpkg-deb --build --root-owner-group "$PKG_ROOT" "$OUT_DIR/pumkin-raid_${VERSION}_${ARCH}.deb"
