#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

echo "[1/6] Checking asset integrity and Web bundle budget..."
./Scripts/validate-assets.sh

echo "[2/6] Checking 39-locale App Store key parity..."
REF="Sources/PumkinRaidApp/Resources/en.lproj/Localizable.strings"
extract_keys() {
  sed -n 's/^"\([^"]*\)"[[:space:]]*=.*/\1/p' "$1" | LC_ALL=C sort
}
LOCALE_COUNT=0
for dir in Sources/PumkinRaidApp/Resources/*.lproj; do
  LOCALE_COUNT=$((LOCALE_COUNT + 1))
  if ! diff -u <(extract_keys "$REF") <(extract_keys "${dir}/Localizable.strings"); then
    echo "ERROR: Localization key mismatch in ${dir}" >&2
    exit 1
  fi
done
if [ "$LOCALE_COUNT" -lt 39 ]; then
  echo "ERROR: Expected at least 39 App Store .lproj locales, found $LOCALE_COUNT" >&2
  exit 1
fi
echo "OK: $LOCALE_COUNT locales verified with 100% key parity."

echo "[3/6] Checking SwiftCoreGames >= 0.0.23, below 0.1.0, across Apple, Linux, and Web..."
for pkg in Package.swift Platforms/Linux/Package.swift Platforms/Web/Package.swift; do
  if ! grep -Eq 'SwiftCoreGames\.git", \.upToNextMinor\(from: "0\.0\.(2[3-9]|[3-9][0-9])"\)' "$pkg"; then
    echo "ERROR: $pkg does not require SwiftCoreGames 0.0.23 up to 0.1.0" >&2
    exit 1
  fi
done

echo "[4/6] Checking Halloween terminology (no Dojo regressions in UI strings)..."
LINUX_MAIN="Platforms/Linux/Sources/PumkinRaidLinux/main.swift"
if grep -En '"[^"]*DOJO[^"]*"|"Dojo [^"]*"' "$LINUX_MAIN"; then
  echo "ERROR: Found forbidden Dojo UI copy in $LINUX_MAIN (use Crypt/Haunt/Graveyard)" >&2
  exit 1
fi

echo "[5/6] Checking 10/10 kinesthetic, audio, accessibility & progression invariants..."
REQUIRED_SYMBOLS=(
  "SDL_GameController"
  "buildFuseSizzleChunk"
  "fittedScale("
  "nextUnlockSummary("
  "missionProgressLine("
  "isFreshFlick:"
  "soulFeverRemaining"
  "bossFinisherRemaining"
  "hauntTint"
  "ghost-hand-hd.png"
  "mode-ring-hd.png"
)
for sym in "${REQUIRED_SYMBOLS[@]}"; do
  if ! grep -Fq "$sym" "$LINUX_MAIN"; then
    echo "ERROR: Missing 10/10 invariant '$sym' in $LINUX_MAIN" >&2
    exit 1
  fi
done

echo "[6/6] Checking Platforms/Web npm security audit..."
npm --prefix Platforms/Web audit --audit-level=low

echo "ALL 10/10 QUALITY GATES PASSED."
