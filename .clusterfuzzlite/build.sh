#!/bin/bash -eu
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
cd "$SRC/PumkinRaidApp"
swiftc -O -parse-as-library -sanitize=fuzzer,address -static-stdlib \
  Sources/PumkinRaidApp/DailyChallengeState.swift .clusterfuzzlite/fuzz_target.swift \
  -o "$OUT/fuzz_target"
