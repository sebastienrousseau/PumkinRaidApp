#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
#
# Serves the built browser game on this machine, plays it with
# Platforms/Web/Scripts/record-demo.mjs, and turns the recording into
# .github/demo.gif. Needs ffmpeg. Run through `make demo`.
set -euo pipefail
cd "$(dirname "$0")/../Platforms/Web"

npx vite preview --host 127.0.0.1 --port 8765 --outDir dist &
server=$!
trap 'kill "$server"' EXIT
npm run record:demo
recording="$(find /tmp/pumkin_recordings -name '*.webm' | head -n 1)"
ffmpeg -y -loglevel error -i "$recording" \
  -vf "fps=12,split[a][b];[a]palettegen=max_colors=128[p];[b][p]paletteuse=dither=bayer" \
  ../../.github/demo.gif
