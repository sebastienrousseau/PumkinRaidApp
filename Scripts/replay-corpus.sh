#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
#
# Runs every input in fuzz/corpus through the fuzz target once, under
# AddressSanitizer. It needs the Swift compiler only, not a fuzzer, so an
# input that once found a bug keeps failing in every build until it is fixed.
set -euo pipefail
cd "$(dirname "$0")/.."

work="$PWD/.build/fuzz"
mkdir -p "$work"
swift package resolve

# Linked by path: on a case-insensitive disk -lSwiftCore finds Swift's own
# libswiftCore instead.
library() {
  swiftc -O -emit-module -emit-library -static -module-name "$1" -I "$work" \
    ".build/checkouts/$1/Sources/$1/"*.swift \
    -emit-module-path "$work/$1.swiftmodule" -o "$work/lib$1Static.a"
}
library SwiftCore
library SwiftCoreGames
swiftc -O -sanitize=address -I "$work" \
  Sources/PumkinRaidApp/DailyChallengeState.swift Sources/PumkinRaidApp/RaidChallenge.swift \
  Sources/PumkinRaidApp/BoundedJSON.swift Sources/PumkinRaidApp/VersionedSave.swift fuzz/fuzz_target.swift fuzz/main.swift \
  "$work/libSwiftCoreGamesStatic.a" "$work/libSwiftCoreStatic.a" -o "$work/replay"
"$work/replay" fuzz/corpus/*
