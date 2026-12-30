#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
#
# Runs the commands in the README's Install section as they are written. Git
# answers for this repository's URL with a copy of the working tree, because
# that is the version the README describes.
set -euo pipefail
cd "$(dirname "$0")/.."

url="https://github.com/sebastienrousseau/PumkinRaidApp.git"
run="$PWD/.build/install-check/$(date +%s)-$$"
mkdir -p "$run/source"
git ls-files -z | while IFS= read -r -d '' file; do
  if [ -f "$file" ]; then printf '%s\0' "$file"; fi
done | tar --null -T - -cf - | tar -xf - -C "$run/source"
git -C "$run/source" init -q
git -C "$run/source" add -A
git -C "$run/source" -c user.name=check -c user.email=check@localhost -c commit.gpgsign=false \
  commit -q --no-verify -m "Working tree"

python3 Scripts/readme-snippet.py "Install" "$url" > "$run/install.sh"
export GIT_CONFIG_COUNT=2
export GIT_CONFIG_KEY_0="url.file://$run/source.insteadOf" GIT_CONFIG_VALUE_0="$url"
export GIT_CONFIG_KEY_1="protocol.file.allow" GIT_CONFIG_VALUE_1="always"
cd "$run"
bash -euo pipefail install.sh
test -x PumkinRaidApp/.build/release/PumkinRaidApp
echo "ok: the README's Install commands build the game"
