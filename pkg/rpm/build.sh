#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
#
# Builds the RPM package. Usage: pkg/rpm/build.sh [binary] [output folder]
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

mkdir -p "$work"/{BUILD,RPMS,SOURCES,SPECS,SRPMS}
QA_RPATHS=8 rpmbuild -bb pkg/rpm/pumkin-raid.spec \
  --define "_topdir $work" \
  --define "_version $version" \
  --define "_binary_path $(realpath "$binary")" \
  --define "_desktop_path $(realpath pkg/pumkin-raid.desktop)" \
  --define "_icon_path $(realpath "$icon")" \
  --define "_man_path $work/pumkin-raid.6" \
  --define "_completion_path $work/pumkin-raid.bash" \
  --define "_resources_path $(realpath "$resources")"
cp "$work"/RPMS/*/*.rpm "$output/"
