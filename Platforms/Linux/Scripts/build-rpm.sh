#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:-0.0.6}"
BINARY="${2:-.build/release/pumkin-raid}"
OUT_DIR="${3:-dist}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
REPO_DIR="$(cd "$ROOT_DIR/../.." && pwd)"
ICON="$REPO_DIR/Sources/PumkinRaidApp/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
DESKTOP="$ROOT_DIR/Packaging/pumkin-raid.desktop"
SPEC="$ROOT_DIR/Packaging/rpm/pumkin-raid.spec"

RPM_TOP="$(mktemp -d)"
trap 'rm -rf "$RPM_TOP"' EXIT
mkdir -p "$RPM_TOP"/{BUILD,RPMS,SOURCES,SPECS,SRPMS} "$OUT_DIR"

# SwiftPM embeds /usr/lib/swift/linux:$ORIGIN on Linux binaries; allow 0x0008 in check-rpaths.
QA_RPATHS=8 rpmbuild -bb "$SPEC" \
  --define "_topdir $RPM_TOP" \
  --define "_version $VERSION" \
  --define "_binary_path $(realpath "$BINARY")" \
  --define "_desktop_path $(realpath "$DESKTOP")" \
  --define "_icon_path $(realpath "$ICON")"

cp "$RPM_TOP"/RPMS/*/*.rpm "$OUT_DIR/"
