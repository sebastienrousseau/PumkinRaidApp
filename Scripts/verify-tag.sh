#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
#
# Fails unless the tag is signed by a key in KEYS.asc, is named after the
# version in the tree, and opens with "PumkinRaidApp v<version>".
# Usage: Scripts/verify-tag.sh v<version>
set -euo pipefail
cd "$(dirname "$0")/.."
tag="$1"
python3 Scripts/check-version.py "${tag#v}"
git -c gpg.format=ssh -c gpg.ssh.allowedSignersFile="$PWD/KEYS.asc" verify-tag "$tag"
subject="$(git for-each-ref --format='%(contents:subject)' "refs/tags/$tag")"
if [ "$subject" != "PumkinRaidApp $tag" ]; then
  echo "tag message is '$subject', expected 'PumkinRaidApp $tag'" >&2
  exit 1
fi
echo "ok: $tag is signed and named"
