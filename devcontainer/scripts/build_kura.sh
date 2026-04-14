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

clone_repo kura --branch main --depth 1 --recursive
record_revision kura "$(pwd)/kura"

cd kura

mkdir -p /etc/yoriito/viss

cd kura
cargo build --release
CARGO_INSTALL_ROOT=/usr cargo install --path .
cp config.yml  /etc/yoriito/viss/
cp server.json /etc/yoriito/viss/

cd ..

cmake -S client/cc -B /build_kura -G Ninja \
  ${C_COMPILER_LAUNCHER_ARG} \
  ${CXX_COMPILER_LAUNCHER_ARG}
cmake --build  /build_kura
cmake --install /build_kura

cd ..
rm -rf kura
