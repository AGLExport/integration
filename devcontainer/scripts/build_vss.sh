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

clone_repo yoriito-vss --branch main --depth 1
record_revision yoriito-vss "$(pwd)/yoriito-vss"

cd yoriito-vss

python3 -m venv .venv
source .venv/bin/activate
cd scripts && bash ./create_vspec.sh && cd ..

mkdir -p /etc/yoriito/viss

if [ -f ./yoriito_vss_v5.0.json ]; then
  VSS_JSON=./yoriito_vss_v5.0.json
else
  VSS_JSON=./artifact/yoriito_vss_v5.0.json
fi
install -m0644 "${VSS_JSON}" /etc/yoriito/viss/vss.json

cd ..
rm -rf yoriito-vss
