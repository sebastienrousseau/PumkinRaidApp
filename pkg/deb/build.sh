#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
#
# Builds the Debian package. Usage: pkg/deb/build.sh [binary] [output folder]
# The same binary always gives the same package.
set -euo pipefail
cd "$(dirname "$0")/../.."

version="$(Scripts/version.sh)"
binary="${1:-Platforms/Linux/.build/release/pumkin-raid}"
output="${2:-dist}"
resources="Sources/PumkinRaidApp/Resources"
icon="$resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
mkdir -p "$output"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
python3 pkg/man.py "$(dirname "$binary")/pumkin-raid.help" "$work"

root="$work/root"
share="$root/usr/share"
umask 022
mkdir -p "$root/DEBIAN" "$share/pumkin-raid/Resources"
install -Dm755 "$binary" "$root/usr/bin/pumkin-raid"
install -Dm644 pkg/pumkin-raid.desktop "$share/applications/pumkin-raid.desktop"
install -Dm644 "$icon" "$share/icons/hicolor/256x256/apps/pumkin-raid.png"
install -Dm644 "$work/pumkin-raid.6" "$share/man/man6/pumkin-raid.6"
gzip -n -9 "$share/man/man6/pumkin-raid.6"
install -Dm644 "$work/pumkin-raid.bash" "$share/bash-completion/completions/pumkin-raid"
cp -R "$resources/Images" "$resources/Audio" "$resources/Fonts" "$share/pumkin-raid/Resources/"
chmod -R u=rwX,go=rX "$root"

cat > "$root/DEBIAN/control" <<EOF
Package: pumkin-raid
Version: $version
Section: games
Priority: optional
Architecture: amd64
Depends: libc6, libstdc++6, libsdl2-2.0-0, libsdl2-image-2.0-0, libsdl2-ttf-2.0-0, libsdl2-mixer-2.0-0
Maintainer: Sebastien Rousseau <sebastienrousseau@users.noreply.github.com>
Description: Fast-paced deterministic arcade slicing game powered by Swift and SDL2
 Native Linux build of PumkinRaid sharing the deterministic SwiftCoreGames
 simulation with Apple and Web releases.
EOF

# dpkg-deb dates every file from this; the changelog's release date by default.
released="$(sed -n 's/^## \[[0-9.]*\] - //p' CHANGELOG.md | head -n 1)"
SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-$(date -u -d "$released" +%s)}"
export SOURCE_DATE_EPOCH
dpkg-deb --build --root-owner-group "$root" "$output/pumkin-raid_${version}_amd64.deb"
