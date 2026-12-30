#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
#
# Builds the release archive from two separate clones, in different folders,
# time zones, locales and umasks, and fails unless the bytes are the same.
set -euo pipefail
cd "$(dirname "$0")/.."

work="$PWD/.build/reproducible/$(date +%s)-$$"
mkdir -p "$work"
git clone -q --no-local . "$work/first"
(umask 077 && git clone -q --no-local . "$work/a-second-folder")
"$work/first/Scripts/archive.sh" "$work/first.tar.gz"
(umask 077 && TZ=Asia/Tokyo LC_ALL=C "$work/a-second-folder/Scripts/archive.sh" "$work/second.tar.gz")
if ! cmp "$work/first.tar.gz" "$work/second.tar.gz"; then
  echo "the release archive is not reproducible" >&2
  exit 1
fi
echo "ok: two clones give the same archive ($(wc -c < "$work/first.tar.gz" | tr -d ' ') bytes)"
