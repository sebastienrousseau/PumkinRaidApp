# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
FROM gcr.io/oss-fuzz-base/base-builder-swift:latest
COPY . $SRC/PumkinRaidApp
COPY .clusterfuzzlite/build.sh $SRC/
WORKDIR $SRC/PumkinRaidApp
