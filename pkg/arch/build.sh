#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
#
# Builds the Arch package. Usage: pkg/arch/build.sh [binary] [output folder]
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

cp pkg/arch/PKGBUILD "$work/PKGBUILD"
export PKGVER="$version"
BINARY_PATH="$(realpath "$binary")"
DESKTOP_PATH="$(realpath pkg/pumkin-raid.desktop)"
ICON_PATH="$(realpath "$icon")"
RESOURCES_PATH="$(realpath "$resources")"
PKGDEST="$(realpath "$output")"
export MAN_PATH="$work/pumkin-raid.6" COMPLETION_PATH="$work/pumkin-raid.bash"
export BINARY_PATH DESKTOP_PATH ICON_PATH RESOURCES_PATH PKGDEST
cd "$work"
makepkg --noconfirm --nodeps --skipchecksums
