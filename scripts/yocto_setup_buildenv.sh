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

# This script sets up the build environment for Yocto Project.
# Please run this script under the directory where poky is located.

usage() {
    echo "Usage: $0 [poky_directory] [--build_dir <build_directory>] [--rm-work] [-j <jobs>]"
    echo ""
    echo "If poky_directory is not specified, it defaults to the current directory."
    echo ""
    echo "Options:"
    echo "  --build_dir <build_directory>  Specify the build directory (default: build)."
    echo "  --rm-work                      Enable rm_work.bbclass."
    echo "  -j <jobs>                      Number of parallel jobs (default: number of CPU cores)."
    exit 1
}

# Default values
WORK_DIR=$(pwd)
BUILD_DIR="build"
RM_WORK=""
JOBS=""
COUNT_POS_ARGS=0

# Parse command line arguments
while (( $# > 0 )); do
    case "$1" in
        -h|--help)
            usage
            ;;
        --build_dir)
            shift
            if [[ -z "$1" ]]; then
                echo "[ERROR] --build_dir requires an argument."
                usage
            fi
            BUILD_DIR="$1"
            ;;
        --rm-work)
            RM_WORK="true"
            ;;
        -j)
            shift
            if [[ -z "$1" ]]; then
                echo "[ERROR] -j requires an argument."
                usage
            fi
            if ! [[ "$1" =~ ^[0-9]+$ ]]; then
                echo "[ERROR] -j requires a numeric argument."
                usage
            fi
            JOBS="$1"
            ;;
        *)
          case $COUNT_POS_ARGS in
            0)
                WORK_DIR="$1"
                ;;
            *)
                echo "[ERROR] Unexpected positional argument '$1'."
                usage
                ;;
          esac
          COUNT_POS_ARGS=$((COUNT_POS_ARGS + 1))
          ;;
    esac
    shift
done

pushd "$WORK_DIR" || exit 1

# Check if poky directory exists
if [[ ! -d "poky" ]]; then
    echo "[ERROR] poky directory not found in $WORK_DIR."
    exit 1
fi

source poky/oe-init-build-env "$BUILD_DIR"

# setup conf/bblayers.conf
bitbake-layers add-layer \
  ../meta-openembedded/meta-oe \
  ../meta-openembedded/meta-python \
  ../meta-openembedded/meta-networking \
  ../meta-openembedded/meta-filesystems \
  ../meta-rust-bin \
  ../meta-flutter \
  ../meta-yoriito \
  ../meta-yoriito-tutorial \
  ../meta-raspberrypi

# Configure conf/local.conf
echo "DISTRO_FEATURES:append = \" systemd usrmerge opengl wayland pam\"" >> conf/local.conf
echo "VIRTUAL-RUNTIME_init_manager = \"systemd\"" >> conf/local.conf
echo "VIRTUAL-RUNTIME_udev = \"systemd\"" >> conf/local.conf

# Machine specific configurations
echo "MACHINE = \"raspberrypi4-64\"" >> conf/local.conf
echo "ENABLE_UART = \"1\"" >> conf/local.conf
echo "MACHINE_EXTRA_RRECOMMENDS:remove = \"linux-firmware-rpidistro-bcm43455 linux-firmware-rpidistro-bcm43456\"" >> conf/local.conf

# Enable rm_work.bbclass if specified
if [ "$RM_WORK" == "true" ]; then
    echo "[INFO] Enabling rm_work.bbclass"
    echo "INHERIT += \"rm_work\"" >> conf/local.conf
else
    echo "[INFO] rm_work.bbclass is not enabled."
fi

# Set number of parallel jobs
if [ "$JOBS" ]; then
    echo "[INFO] Setting number of parallel jobs to $JOBS"
    echo "BB_NUMBER_THREADS = \"$JOBS\"" >> conf/local.conf
    echo "PARALLEL_MAKE = \"-j $JOBS\"" >> conf/local.conf
fi

# Final message
echo "[INFO] Build environment setup complete."
echo "[INFO] Please run 'source oe-init-build-env $BUILD_DIR' to activate the build environment."
echo "[INFO] After activation, you can run 'bitbake <recipe>' to build your images or packages."
echo "[INFO] To clean the build directory, run 'bitbake -c cleanall <recipe>' or 'bitbake -c cleansstate <recipe>'."
echo "[INFO] To start the build of a runtime image, run 'bitbake core-image-weston'"
echo "[INFO] To start the build of a SDK, run 'bitbake core-image-weston -c populate_sdk'"
