# Integration

This repository is the central integration point for the Yocto Linux and devcontainer.

It orchestrates the build and deployment of the Yocto Linux image and the devcontainer.

# Overview

This repository provides the following items:

- Yocto Image & SDK:
  - Yoriito Reference OS Image and SDK based on `core-image-weston`.
  - Currently, the following MACHINE are supported:
    - `raspberrypi4-64`
- Devcontainer:
  - A Docker-based development container image for Yoriito components.

## Yocto Build

This layer provides the repo manifest to build the Yoriito Reference OS Image and SDK.

This layer has the helper script to build the Yocto image and SDK on CI/CD.

- `scripts/yocto_fetch.sh`: Fetches the Yocto layers and repositories.
- `scripts/yocto_setup_buildenv.sh`: Sets up the Yocto build environment(conf/local.conf, bblayers.conf).
- `scripts/yocto_archive.sh`: Archives the Yocto build output to create the upload artifact for Github Releases.
- `scripts/create_srcrev_summary.sh`: Creates a summary of the source revisions used in the build.
- `scripts/update_repo.py`: Updates the repo manifest to the latest revisions of the Yocto layers and repositories.

## Devcontainer

This layer provides the Dockerfile and configurations to build the devcontainer image.

Please see `devcontainer/`.

This layer has the helper script to build the devcontainer image on CI/CD.

- `scripts/build_devcontainer.sh`: Builds the devcontainer image.
- `scripts/push_devcontainer.sh`: Pushes the devcontainer image to the Docker registry. (Run this on only CI/CD)

# Quick Start
## Yocto Build

- Fetch Yocto layers:
  ```bash
  cd /path/to/your-workspace
  ./scripts/yocto_fetch.sh
  ```
- Setup Yocto build environment:
  ```bash
  ./scripts/yocto_setup_buildenv.sh --rm-work -j $(nproc)
  source poky/oe-init-build-env build
  ```
- Build the Yocto image and SDK:
  ```bash
  bitbake core-image-weston
  bitbake core-image-weston -c populate_sdk
  ```

## Devcontainer

- Build the devcontainer image:
  ```bash
  ./scripts/build_devcontainer.sh
  ```

# Versioning

This repository represents the Yoriito Official version.

Versions follow Semantic Versioning and are managed automatically by the Release workflow using conventional commits.

The current version is always stored in the VERSION file at the repository root.

Pre-release builds use the rc suffix by default (e.g., v1.2.0-rc1).

# CI/CD

There are three top-level workflows:

- `release`:
  - Triggered by pushes to the `main` branch.
  - Bumps version, create Github Release
- `on_release`:
  - Triggered by the `release` workflow.
  - Builds the Yocto image and SDK, devcontainer image, and pushes them to the Github Releases.
- `nightly`:
  - runs every day at midnight.
  - Update the repo manifest. And if there are changes, builds the Yocto image and SDK, devcontainer image, and pushes them to the Github Releases.

see [docs/workflows.md](docs/workflows.md) for more details.
