#!/bin/bash -eu
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
mkdir -p "$SRC/swiftcore-build"
swiftc -O -emit-module -emit-library -static \
  -module-name SwiftCore \
  "$SRC/SwiftCore/Sources/SwiftCore/"*.swift \
  -emit-module-path "$SRC/swiftcore-build/SwiftCore.swiftmodule" \
  -o "$SRC/swiftcore-build/libSwiftCore.a"

cd "$SRC/PumkinRaidApp"
swiftc -O -parse-as-library -sanitize=fuzzer,address -static-stdlib \
  -I "$SRC/swiftcore-build" -L "$SRC/swiftcore-build" -lSwiftCore \
  Sources/PumkinRaidApp/DailyChallengeState.swift .clusterfuzzlite/fuzz_target.swift \
  -o "$OUT/fuzz_target"
