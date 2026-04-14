#!/usr/bin/env python3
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

import argparse
import subprocess
import os
import sys
from xml.etree import ElementTree as ET

class RepoProject:
    """Class to represent a project in a repo manifest."""
    def __init__(self, name: str, path: str, remote: str, upstream: str, revision: str = ""):
        self.name = name
        self.path = path
        self.remote = remote
        self.upstream = upstream
        self.revision = revision

    def __repr__(self):
        return f"RepoProject(name={self.name}, path={self.path}, remote={self.remote}, upstream={self.upstream}, revision={self.revision})"

def enumerate_target_projects_from_xml(root: ET.Element, targets: [str]) -> RepoProject:
    """Parse the repo manifest XML file and return a list of RepoProject objects."""
    for project in root.findall('project'):
        path = project.get("path", "")
        if path in targets:
            name = project.get("name", "")
            remote = project.get("remote", "")
            upstream = project.get("upstream", "")
            revision = project.get("revision", "")
            yield RepoProject(name, path, remote, upstream, revision)

def get_remote_url(root: ET.Element) -> dict[str, str]:
    """Extract remote URLs from the repo manifest XML."""
    remotes = {}
    for remote in root.findall('remote'):
        name = remote.get("name", "")
        fetch = remote.get("fetch", "")
        if name and fetch:
            remotes[name] = fetch
    return remotes

def is_sha(value: str) -> bool:
    return len(value) == 40 and all(c in '0123456789abcdefABCDEF' for c in value)

def get_ref_from_upstream(upstream: str) -> str | None:
    """Get the reference name from the upstream string."""
    if is_sha(upstream):
        # This is commit has, so revision should be pinned
        return None
    if upstream.startswith("refs/heads/"):
        # This is a branch, so we can use it directly
        return upstream
    if upstream.startswith("refs/"):
        # This is a tag or other ref, we should not use it
        return None
    # Short name, assume it's a branch
    return f"refs/heads/{upstream}"

def get_latest_revision_on_upstream(url: str, ref: str) -> str | None:
    """Get the latest revision from the upstream repository."""
    try:
        result = subprocess.run(
            ["git", "ls-remote", url, ref],
            capture_output=True,
            text=True,
            check=True
        )
        lines = result.stdout.strip().splitlines()
        if lines:
            return lines[0].split()[0]  # Return the commit hash
    except subprocess.CalledProcessError as e:
        print(f"[ERROR] Failed to get latest revision from {url} for ref {ref}: {e}", file=sys.stderr)
        sys.exit(1)
    return None

def update_repo_manifest(manifest_path: str, targets: [str]):
    """Update the repo manifest XML file with the specified targets."""
    try:
        tree = ET.parse(manifest_path)
        root = tree.getroot()
    except ET.ParseError as e:
        print(f"[ERROR] Failed to parse manifest file {manifest_path}: {e}", file=sys.stderr)
        sys.exit(1)
    except FileNotFoundError as e:
        print(f"[ERROR] Manifest file {manifest_path} not found: {e}", file=sys.stderr)
        sys.exit(1)
    except Exception as e:
        print(f"[ERROR] An unexpected error occurred: {e}", file=sys.stderr)
        sys.exit(1)

    remotes = get_remote_url(root)
    updated_projects = []

    for project in enumerate_target_projects_from_xml(root, targets):
        print(f"[INFO] Updating project: {project.path}")
        url = os.path.join(remotes[project.remote], project.name)
        ref = get_ref_from_upstream(project.upstream)
        if ref is None:
            print(f"[INFO] Project {project.name} is pinned to a commit hash, skipping update.")
            continue
        latest_revision = get_latest_revision_on_upstream(url, ref)
        if latest_revision:
            if latest_revision != project.revision:
                print(f"[INFO] Updating {project.name} from {project.revision} to {latest_revision}")
                project.revision = latest_revision
                updated_projects.append(project)
            else:
                print(f"[INFO] {project.name} is already up-to-date.")
        else:
            print(f"[ERROR] Could not find latest revision for {project.name} at {url} for ref {ref}", file=sys.stderr)
            continue
    if updated_projects:
        for project in updated_projects:
            for proj in root.findall('project'):
                if proj.get("path") == project.path:
                    proj.set("revision", project.revision)
        tree.write(manifest_path, encoding='utf-8', xml_declaration=True)
        print(f"[INFO] Manifest file {manifest_path} updated successfully.")
    else:
        print("[INFO] No projects were updated.")

def main():
    parser = argparse.ArgumentParser(description="Update repo manifest with latest revisions from upstream.")
    parser.add_argument("manifest", help="Path to the repo manifest XML file.")
    parser.add_argument("targets", nargs='+', help="List of project paths to update in the manifest.")
    args = parser.parse_args()

    if not os.path.isfile(args.manifest):
        print(f"[ERROR] Manifest file {args.manifest} does not exist.", file=sys.stderr)
        sys.exit(1)

    update_repo_manifest(args.manifest, args.targets)

if __name__ == "__main__":
    main()
