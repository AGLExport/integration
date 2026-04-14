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

MODE="${1:-}"

# clone repo if not exists
fetch() {
  if [ ! -d "vehicle-api" ]; then
    clone_repo vehicle-api --branch main --depth 1
    record_revision vehicle-api "$(pwd)/vehicle-api"
  fi
}

build_lib() {
  fetch
  cmake -S vehicle-api -B /build_vehicle-api \
    -G Ninja \
    -DENABLE_DOCS=OFF \
    -DENABLE_TESTS=OFF \
    -DENABLE_INTEGRATION_TESTS=OFF \
    ${C_COMPILER_LAUNCHER_ARG} \
    ${CXX_COMPILER_LAUNCHER_ARG}
    
  cmake --build /build_vehicle-api
  cmake --install /build_vehicle-api
}

build_test() {
  fetch
  # This build step is too heavy, so if enabling ccache,
  # the memory usage will be too high,
  # so the machine will be crashed.
  # So, we disable ccache for this step.
  cmake -S vehicle-api -B /build_vehicle-api \
    -G Ninja \
    -DENABLE_DOCS=OFF \
    -DENABLE_TESTS=ON \
    -DENABLE_INTEGRATION_TESTS=OFF

  cmake --build /build_vehicle-api
  rm -rf vehicle-api
}

build_integration-test() {
  fetch
  # This build step is too heavy, so if enabling ccache,
  # the memory usage will be too high,
  # so the machine will be crashed.
  # So, we disable ccache for this step.
  cmake -S vehicle-api -B /build_vehicle-api \
    -G Ninja \
    -DENABLE_DOCS=OFF \
    -DENABLE_TESTS=ON \
    -DENABLE_INTEGRATION_TESTS=ON

  cmake --build /build_vehicle-api
  rm -rf vehicle-api
}

case "${MODE}" in
  --lib ) build_lib ;;
  --test ) build_test ;;
  --integration-test ) build_integration-test ;;
  * ) echo "Usage: $0 [--lib|--test|--integration-test]"; exit 1 ;;
esac
