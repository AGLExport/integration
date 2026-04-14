#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
#
# Copyright 2026 JASPAR
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

set -euo pipefail

source "$(dirname "$0")/common.sh"

WORKDIR=$(pwd)
PROTOBUF_VERSION="${PROTOBUF_VERSION:?PROTOBUF_VERSION is not set}"

git clone --branch "${PROTOBUF_VERSION}" --depth 1 \
  https://github.com/protocolbuffers/protobuf.git
cd protobuf
git submodule update --init --recursive

./autogen.sh
if command -v ccache &> /dev/null; then
  CC="ccache clang" CXX="ccache clang++" ./configure --prefix=/usr
else
  CC="clang" CXX="clang++" ./configure --prefix=/usr
fi
make -j"$(nproc)"
make install
ldconfig

# cmake target
cmake \
  -S ${WORKDIR}/protobuf/cmake \
  -B /build_protobuf \
  -G Ninja \
  -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
  -DCMAKE_BUILD_TYPE=Release \
  ${C_COMPILER_LAUNCHER_ARG} \
  ${CXX_COMPILER_LAUNCHER_ARG}
cmake --build /build_protobuf
cmake --install /build_protobuf
ldconfig

cd ..
rm -rf protobuf
