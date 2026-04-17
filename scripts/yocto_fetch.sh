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

# This script fetches the Yocto layers based on default.xml placed at this repository.
# fetched layers will be placed at the directory where you run this script.

THIS_DIR=$(dirname "$(readlink -f "$0")")
PROJECT_ROOT=$(readlink -f "$THIS_DIR/..")
REPO_BIN="$PROJECT_ROOT/bin/repo"

usage() {
    echo "Usage: $0 [-h, --help] [-j <jobs>]"
    echo "Options:"
    echo "  -h, --help     Show this help message"
    echo "  -b             Specify the branch to fetch (default: main)"
    echo "  -l             Use the current local HEAD of this repository. When this option is set, the -b option is ignored."
}

JOBS=$(nproc)
BRANCH="main"
USE_LOCAL_HEAD=false

while (( $# > 0 )); do
    case "$1" in
        -h|--help)
            usage
            exit 0
            ;;
        -j)
            shift
            if [[ -z "$1" ]]; then
                echo "[ERROR] -j requires an argument."
                usage
                exit 1
            fi
            if ! [[ "$1" =~ ^[0-9]+$ ]]; then
                echo "[ERROR] -j requires a numeric argument."
                usage
                exit 1
            fi
            JOBS="$1"
            ;;
        -b)
            shift
            if [[ -z "$1" ]]; then
                echo "[ERROR] -b requires an argument."
                usage
                exit 1
            fi
            BRANCH="$1"
            ;;
        -l)
            USE_LOCAL_HEAD=true
            ;;
        *)
            echo "[ERROR] Found invalid option '$1'."
            usage
            exit 1
            ;;
    esac
    shift
done

PROJECT_URL=$(git -C "${PROJECT_ROOT}" remote get-url origin)

if [ "${USE_LOCAL_HEAD}" = true ]; then
  PROJECT_REV=$(git -C "${PROJECT_ROOT}" rev-parse HEAD)
  ${REPO_BIN} init -u "${PROJECT_URL}" -b "${PROJECT_REV}" --depth=1 --no-repo-verify
  ${REPO_BIN} sync -j "${JOBS}" --no-clone-bundle --no-tags --no-repo-verify
else
  ${REPO_BIN} init -u "${PROJECT_URL}" -b "${BRANCH}" --depth=1 --no-repo-verify
  ${REPO_BIN} sync -j "${JOBS}" --no-clone-bundle --no-tags --no-repo-verify
fi
