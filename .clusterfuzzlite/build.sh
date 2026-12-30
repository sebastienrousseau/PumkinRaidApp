#!/bin/bash -eu
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
library() {
  swiftc -O -emit-module -emit-library -static -module-name "$1" \
    -I "$SRC/libraries" "$SRC/$1/Sources/$1/"*.swift \
    -emit-module-path "$SRC/libraries/$1.swiftmodule" -o "$SRC/libraries/lib$1.a"
}
mkdir -p "$SRC/libraries"
library SwiftCore
library SwiftCoreGames

cd "$SRC/PumkinRaidApp"
swiftc -O -parse-as-library -sanitize=fuzzer,address -static-stdlib \
  -I "$SRC/libraries" -L "$SRC/libraries" -lSwiftCoreGames -lSwiftCore \
  Sources/PumkinRaidApp/DailyChallengeState.swift Sources/PumkinRaidApp/RaidChallenge.swift \
  Sources/PumkinRaidApp/BoundedJSON.swift Sources/PumkinRaidApp/VersionedSave.swift fuzz/fuzz_target.swift \
  -o "$OUT/fuzz_target"
zip -q -j "$OUT/fuzz_target_seed_corpus.zip" fuzz/corpus/*
