# GitHub Actions — Workflows

## Flow

```
Push to main -> release.yml -> on_release.yml --> _yocto-build.yml
                                              ├── _devcontainer-build.yml
                                              └── _record-revisions.yml

Daily cron -> nightly.yml --> _manifest-update.yml
                          ├── _yocto-build.yml
                          ├── _devcontainer-build.yml
                          └── _record-revisions.yml
```

## Workflows

| Workflow | Description |
|---|---|
| `release.yml` | Detects conventional commits, bumps the version, and creates a GitHub Release. |
| `on_release.yml` | Triggered on release completion; builds and publishes all artefacts for the released tag. |
| `nightly.yml` | Checks for upstream layer updates daily; rebuilds and publishes a nightly snapshot if changes are found. |
| `_manifest-update.yml` | Updates `default.xml` with the latest commits from tracked upstream branches and commits the result. |
| `_yocto-build.yml` | Builds `core-image-weston` and the SDK on the self-hosted Yocto runner and uploads artefacts to the GitHub Release. |
| `_devcontainer-build.yml` | Builds and pushes the devcontainer image to GHCR and Docker Hub. |
| `_record-revisions.yml` | Appends a source revision summary to the body of a GitHub Release. |
