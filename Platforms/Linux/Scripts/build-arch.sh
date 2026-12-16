#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:-0.0.6}"
BINARY="${2:-.build/release/pumkin-raid}"
OUT_DIR="${3:-dist}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
REPO_DIR="$(cd "$ROOT_DIR/../.." && pwd)"
ICON="$REPO_DIR/Sources/PumkinRaidApp/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
RESOURCES="$REPO_DIR/Sources/PumkinRaidApp/Resources"
DESKTOP="$ROOT_DIR/Packaging/pumkin-raid.desktop"

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT
mkdir -p "$OUT_DIR"
cp "$ROOT_DIR/Packaging/PKGBUILD" "$WORK_DIR/PKGBUILD"

export PKGVER="$VERSION"
export BINARY_PATH="$(realpath "$BINARY")"
export DESKTOP_PATH="$(realpath "$DESKTOP")"
export ICON_PATH="$(realpath "$ICON")"
export RESOURCES_PATH="$(realpath "$RESOURCES")"
export PKGDEST="$(realpath "$OUT_DIR")"

(
  cd "$WORK_DIR"
  makepkg --noconfirm --nodeps --skipchecksums
)
