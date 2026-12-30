#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
#
# Writes the source archive of HEAD. Usage: Scripts/archive.sh <file.tar.gz>
# File order, times and modes come from the commit, and gzip records no name
# or time, so the same commit always gives the same bytes.
set -euo pipefail
output="$1"
root="$(cd "$(dirname "$0")/.." && pwd)"
version="$("$root/Scripts/version.sh")"
git -C "$root" -c tar.umask=0022 archive --format=tar --prefix="PumkinRaidApp-$version/" HEAD | gzip -n -9 > "$output"
