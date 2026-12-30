#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
#
# Prints the version being built: the newest heading of CHANGELOG.md.
set -euo pipefail
sed -n 's/^## \[\([0-9][0-9.]*\)\].*/\1/p' "$(dirname "$0")/../CHANGELOG.md" | head -n 1
