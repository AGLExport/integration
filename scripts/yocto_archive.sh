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

# This script collects the Yocto build result and archives it.

usage() {
    echo "Usage: $0 --machine <machine> --tmp-dir <tmp_dir>"
    echo ""
    echo "Options:"
    echo "  -h, --help          Show this help message"
    echo "  --tmp-dir <tmp_dir> Specify the temporary directory to use (default: current directory)"
    echo "  --machine <machine> Specify the machine type (default: raspberrypi4-64)"
    exit 1
}

# Default values
MACHINE="raspberrypi4-64"
TMP_DIR="$(pwd)"

# Parse command line arguments
while (( $# > 0 )); do
    case "$1" in
        -h|--help)
            usage
            ;;
        --tmp-dir)
          shift
          if [[ -z "$1" ]]; then
            echo "[ERROR] --tmp-dir requires an argument."
            exit 1
          fi
          TMP_DIR="$1"
          if [[ ! -d "$TMP_DIR" ]]; then
            echo "[ERROR] The specified temporary directory '$TMP_DIR' does not exist."
            exit 1
          fi
          ;;
        --machine)
          shift
          if [[ -z "$1" ]]; then
            echo "[ERROR] --machine requires an argument."
            exit 1
          fi
          MACHINE="$1"
          ;;
        *)
          echo "[ERROR] Unknown argument: '$1'."
          usage
          ;;
    esac
    shift
done

case "$MACHINE" in
  "raspberrypi4-64" )
    IMAGE_DIR="$TMP_DIR/deploy/images/raspberrypi4-64"
    SDK_DIR="$TMP_DIR/deploy/sdk"
    ARCHIVE_NAME="yocto-raspberrypi4-64.tar.gz"
    COLLECT_ITEMS=(
      "${IMAGE_DIR}/core-image-weston-raspberrypi4-64.rootfs.tar.gz"
      "${IMAGE_DIR}/core-image-weston-raspberrypi4-64.rootfs.wic.bz2"
      "${IMAGE_DIR}/Image"
      "${IMAGE_DIR}/mcp2515-can0.dtbo"
      "${IMAGE_DIR}/mcp2515-can1.dtbo"
      "${IMAGE_DIR}/bootfiles/"
      "${IMAGE_DIR}/modules-raspberrypi4-64.tgz"
    )
    SDK_GLOB="${SDK_DIR}/poky-glibc-x86_64-core-image-weston-cortexa72-raspberrypi4-64-toolchain-*.sh"
    ;;
  * )
    echo "[ERROR] Unsupported MACHINE '$MACHINE'."
    exit 1
    ;;
esac

# Archive
CURRENT_DIR=$(pwd)
WORK_DIR=$(mktemp -d)
trap 'rm -rf "$WORK_DIR"' EXIT

for item in "${COLLECT_ITEMS[@]}"; do
    if [[ -e "$item" ]]; then
        cp -rL "$item" "$WORK_DIR"
    else
        echo "[ERROR] File '$item' does not exist"
        exit 1
    fi
done

pushd "$WORK_DIR" > /dev/null || exit 1
tar -czf "$ARCHIVE_NAME" *
mv "$ARCHIVE_NAME" "$CURRENT_DIR"
popd > /dev/null || exit 1
echo "Archive created: $CURRENT_DIR/$ARCHIVE_NAME"

# Collect SDK
SDK_FILES=( $SDK_GLOB )
if [[ ${#SDK_FILES[@]} -eq 0 || ! -f "${SDK_FILES[0]}" ]]; then
    echo "[ERROR] No SDK files found in '$SDK_DIR'."
    exit 1
else
    cp "${SDK_FILES[0]}" "$CURRENT_DIR"
    echo "SDK archive created: $CURRENT_DIR/${SDK_FILES[0]}"
fi
