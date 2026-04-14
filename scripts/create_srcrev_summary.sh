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

if [[ $# -eq 0 ]]; then
  echo "Usage: $0 <layer_dir>..." >&2
  exit 1
fi

declare -A seen
declare -a entries

for layer_dir in "$@"; do
  [[ -d "$layer_dir" ]] || {
    echo "[WARNING] Layer directory not found: $layer_dir" >&2
    continue
  }

  while IFS= read -r file; do
    # collect files which have SRC_URI and SRCREV
    grep -qP '^SRC_URI.*git(sm)?://' "$file" || continue
    grep -qP '^SRCREV\s*=' "$file"           || continue

    # parse SRC_URI to extract repo name etc
    raw=$(grep -oP 'git(sm)?://[^;"\s]+' "$file" | head -1)
    raw=${raw#gitsm://}
    raw=${raw#git://}
    raw=${raw%%.git}
    raw=${raw%%\;*}

    repo_url="https://${raw}"
    repo_name="${raw##*/}"

    # Extract SRCREV
    revision=$(grep -oP '^SRCREV\s*=\s*"[^"]+"' "$file" | head -1 | grep -oE '"[^"]+"' | tr -d '"')

    [[ -z "$revision" ]] && continue

    key="${repo_name}|${repo_url}"

    [[ -v seen["$key"] ]] && continue

    seen["$key"]=1
    entries+=("${repo_name}|${repo_url}|${revision}")
  done < <(find "$layer_dir" -type f \( -name '*.bb' -o -name '*.inc' \) 2>/dev/null | sort)
done

# Show summary
for entry in "${entries[@]}"; do
  IFS='|' read -r repo_name repo_url revision <<< "$entry"
  echo "- **[${repo_name}](${repo_url})**: \`${revision}\`"
done
