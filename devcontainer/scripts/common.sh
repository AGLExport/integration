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

export REVISION_FILE="/etc/build_revisions"

C_COMPILER_LAUNCHER_ARG=""
CXX_COMPILER_LAUNCHER_ARG=""
# check if ccache is installed
if command -v ccache &> /dev/null; then
  C_COMPILER_LAUNCHER_ARG="-DCMAKE_C_COMPILER_LAUNCHER=ccache"
  CXX_COMPILER_LAUNCHER_ARG="-DCMAKE_CXX_COMPILER_LAUNCHER=ccache"
fi
export C_COMPILER_LAUNCHER_ARG
export CXX_COMPILER_LAUNCHER_ARG

clone_repo() {
  local repo_name="$1"; shift
  local repo_name="${repo_name}${REPO_SUFFIX:-}"
  local base_url="https://${REPO_HOST}/${REPO_ORG}"

  if [ -f /run/secrets/github_pat ]; then
    local pat
    pat=$(cat /run/secrets/github_pat)

    if [ -n "${pat}" ]; then
      # Use the personal access token for authentication
      local auth_domain="https://x-access-token:${pat}@${REPO_HOST}"
      GIT_CONFIG_GLOBAL=$(mktemp)
      export GIT_CONFIG_GLOBAL
      git config --global --add url."${auth_domain}/.insteadOf" "https://${REPO_HOST}/"
    else
      echo "No personal access token found, cloning without authentication."
    fi
  fi

  git clone "$@" "${base_url}/${repo_name}.git"

  if [ -n "${GIT_CONFIG_GLOBAL:-}" ]; then
    rm -f "${GIT_CONFIG_GLOBAL}"
    unset GIT_CONFIG_GLOBAL
  fi
}

record_revision() {
  local repo_name="${1}"
  local repo_path="${2}"
  local repo_name="${repo_name}${REPO_SUFFIX:-}"

  local rev
  rev=$(git -C "${repo_path}" rev-parse HEAD || echo "unknown")
  echo "${repo_name} ${rev}" >> "${REVISION_FILE}"

  # sumodule
  if [ -f "${repo_path}/.gitmodules" ]; then
    git -C "${repo_path}" submodule foreach --quiet \
      "echo \"\${name} \$(git rev-parse HEAD)\" >> \"${REVISION_FILE}\""
  fi
}
