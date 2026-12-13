# SPDX-FileCopyrightText: 2026 Sebastien Rousseau
# SPDX-License-Identifier: Apache-2.0 OR MIT
FROM gcr.io/oss-fuzz-base/base-builder-swift:latest
RUN git clone --depth 1 --branch v0.0.1 https://github.com/sebastienrousseau/SwiftCore.git $SRC/SwiftCore
COPY . $SRC/PumkinRaidApp
COPY .clusterfuzzlite/build.sh $SRC/
WORKDIR $SRC/PumkinRaidApp
