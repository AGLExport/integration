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
if [ -z "${GITHUB_PAT}" ] || [ -z "${GITHUB_USER}" ]; then
  echo "GITHUB_PAT and GITHUB_USER environment variables must be set."
  exit 1
fi

# arguemnts
usage() {
  echo "Usage: $0 [--latest] [--nightly] [--force-version <version>]"
  echo "  --latest: Build and push the latest version of the devcontainer image."
  echo "  --nightly: Build and push the nightly version of the devcontainer image."
  echo "  --force-version <version>: Force the version to push (optional)."
  echo "  --delete: Delete the local image after pushing."
  echo "  --docker-hub: push to Docker Hub also."
  exit 1
}
LATEST_RELEASE="false"
NIGHTLY_RELEASE="false"
DO_DELETE="false"
PUSH_DOCKER_HUB="false"
while (( $# > 0 )); do
  case "$1" in
    --latest)
      LATEST_RELEASE="true"
      ;;
    --nightly)
      NIGHTLY_RELEASE="true"
      ;;
    --force-version)
      shift
      if [[ -z "$1" ]]; then
        echo "[ERROR] --force-version requires an argument."
        usage
      fi
      FORCE_VERSION="$1"
      ;;
    --delete)
      DO_DELETE="true"
      ;;
    --docker-hub)
      PUSH_DOCKER_HUB="true"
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

# For latest and nightly releases
if [ "${LATEST_RELEASE}" == "true" ]; then
  # if latest release, tag the image with latest
  TAG_LATEST="${TAG_BASE}:latest"
  docker tag "${TAG}" "${TAG_LATEST}"
  echo "Tagged ${TAG} as ${TAG_LATEST}"
fi
if [ "${NIGHTLY_RELEASE}" == "true" ]; then
  # if nightly release, tag the image with nightly
  TAG_NIGHTLY="${TAG_BASE}:nightly"
  docker tag "${TAG}" "${TAG_NIGHTLY}"
  echo "Tagged ${TAG} as ${TAG_NIGHTLY}"
fi

# if not prerelease, push the image to Docker Hub also
if [ "${PRERELEASE}" != "true" ] && [ "${PUSH_DOCKER_HUB}" == "true" ]; then
  # login to Docker Hub
  # Check if DOCKER_USER and DOCKER_PASSWORD are set
  if [ -z "${DOCKER_USER}" ] || [ -z "${DOCKER_PASSWORD}" ]; then
    echo "DOCKER_USER and DOCKER_PASSWORD environment variables must be set to push to Docker Hub."
    exit 1
  fi
  if ! docker login -u "${DOCKER_USER}" -p "${DOCKER_PASSWORD}"; then
    echo "Failed to login to Docker Hub"
    exit 1
  fi
  docker push "${TAG}"
  if [ "${LATEST_RELEASE}" == "true" ]; then
    docker push "${TAG_LATEST}"
  fi
  if [ "${NIGHTLY_RELEASE}" == "true" ]; then
    docker push "${TAG_NIGHTLY}"
  fi
fi

# login to GitHub Container Registry
if ! docker login ghcr.io -u "${GITHUB_USER}" -p "${GITHUB_PAT}"; then
  echo "Failed to login to GitHub Container Registry"
  exit 1
fi

# push all image to ghcr.io
docker tag "${TAG}" "ghcr.io/${TAG}"
docker push "ghcr.io/${TAG}"
if [ "${LATEST_RELEASE}" == "true" ]; then
  docker tag "${TAG_LATEST}" "ghcr.io/${TAG_LATEST}"
  docker push "ghcr.io/${TAG_LATEST}"
fi
if [ "${NIGHTLY_RELEASE}" == "true" ]; then
  docker tag "${TAG_NIGHTLY}" "ghcr.io/${TAG_NIGHTLY}"
  docker push "ghcr.io/${TAG_NIGHTLY}"
fi

# cleanup
if [ "${DO_DELETE}" == "true" ]; then
  echo "[INFO] Deleting local images..."
  docker rmi "${TAG}"
  docker rmi "ghcr.io/${TAG}"
  if [ "${LATEST_RELEASE}" == "true" ]; then
    docker rmi "${TAG_LATEST}"
    docker rmi "ghcr.io/${TAG_LATEST}"
  fi
  if [ "${NIGHTLY_RELEASE}" == "true" ]; then
    docker rmi "${TAG_NIGHTLY}"
    docker rmi "ghcr.io/${TAG_NIGHTLY}"
  fi
else
  echo "[INFO] Not deleting local images, use --delete to delete them."
  exit 0
fi
