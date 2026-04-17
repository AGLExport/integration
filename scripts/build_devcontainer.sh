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

THIS_DIR=$(dirname $(readlink -f "$0"))
PROJECT_ROOT=$(readlink -f "$THIS_DIR/..")
DEVCONTAINER_DIR="$PROJECT_ROOT/devcontainer"
# Check if GITHUB_PAT and GITHUB_USER are set
if [ -z "${GITHUB_PAT}" ]; then
  echo "[WARNING] GITHUB_PAT environment variable is not set."
  echo "          Access to private repositories may fail."
fi

# arguemnts
usage() {
  echo "Usage: $0 [--force-version <version>] [--repo-suffix <suffix>]"
  echo "  --force-version <version>  Force the version to build"
  echo "  --repo-suffix <suffix>     Suffix to append to the repository name (optional)"
  exit 1
}
FORCE_VERSION=""
REPO_SUFFIX=""
while (( $# > 0 )); do
  case "$1" in
    --force-version)
      shift
      if [[ -z "$1" ]]; then
        echo "[ERROR] --force-version requires an argument."
        usage
      fi
      FORCE_VERSION="$1"
      ;;
    --repo-suffix)
      shift
      if [[ -z "$1" ]]; then
        echo "[ERROR] --repo-suffix requires an argument."
        usage
      fi
      REPO_SUFFIX="$1"
      ;;
    --help|-h)
      usage
      ;;
    *)
      usage
      ;;
  esac
  shift
done

# parse VERSION
source "${PROJECT_ROOT}/VERSION"

TAG_BASE="yoriito/devcontainer"
if [ "${PRERELEASE}" = "true" ]; then
  TAG_VERSION="${VERSION_PREFIX}${VERSION_CORE}-${PRERELEASE_TAG}${PRERELEASE_REV}"
else
  TAG_VERSION="${VERSION}"
fi
if [[ -n "${FORCE_VERSION}" ]]; then
  # If FORCE_VERSION is set, use it instead of the VERSION from the VERSION file
  TAG_VERSION="${FORCE_VERSION}"
  echo "[INFO] Using forced version: ${TAG_VERSION}"
fi
TAG="${TAG_BASE}:${TAG_VERSION}"

# create secret file if GITHUB_PAT is set
SECRET_ARG=""
if [ -n "${GITHUB_PAT}" ]; then
  echo "[INFO] Created secret file \"${DEVCONTAINER_DIR}/.secrets\" with GITHUB_PAT."
  echo "${GITHUB_PAT}" > "${DEVCONTAINER_DIR}/.secrets"
  SECRET_ARG="--secret id=github_pat,src=${DEVCONTAINER_DIR}/.secrets"
else
  echo "[INFO] GITHUB_PAT is not set, skipping secret file creation."
fi

# Build the devcontainer image
docker build ${DEVCONTAINER_DIR} \
  --build-arg VERSION="${VERSION}" \
  --build-arg REPO_SUFFIX="${REPO_SUFFIX}" \
  ${SECRET_ARG} \
  -t "${TAG}"
