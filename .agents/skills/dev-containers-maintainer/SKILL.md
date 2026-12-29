---
name: dev-containers-maintainer
description: Create, update, and build base and final dev-container images in the `agents-dev` repository.
---

# Maintaining Dev Container Images (`agents-dev`)

You are adding or modifying dev container images under `dev-containers/` in `agents-dev`.

## Core Principles

- All base and final images are built and published by `agents-dev` to ensure reproducible environments without depending on mutable third-party base tags.
- Every image directory MUST contain a `VERSION` file with a semantic version (e.g., `0.1.0`). Always increment `VERSION` whenever modifying `Dockerfile`, build arguments, or container settings.
- Keep final images minimal: common OS setup, user creation, `nvm`/`Node.js`, `cline`, and `/pre-start.sh` live in base images via shared scripts in `.scripts/`.

## Directory Layout

- `dev-containers/example.env` — reference `.env` template copied to consumer projects as `.devcontainer/.env` on sync.
- `dev-containers/.scripts/` — shared scripts copied into the Docker build context before every build:
  - `apt-install.sh` — non-interactive `apt-get` wrapper with retries and cache cleanup.
  - `init-base.sh` — sets up non-root user/group, VS Code Server directories, passwordless `sudo` with `env_keep`, global `nvm` + `Node.js` + `cline` under `/usr/local/nvm` (symlinked into `/usr/local/bin`), and permissions on `/pre-start.sh`.
  - `pre-start.sh` — runtime container initialization script invoked via `postCreateCommand`.
  - `prompt-run.sh` — run `cline` command with prompt written in `.prompt-input.md`.
- `dev-containers/base/<base-name>/` — base OS/runtime images (`Dockerfile`, `VERSION`, optional `build-args.yaml`, optional `labels.yaml`).
- `dev-containers/final/<final-name>/` — project-ready images built on top of a base image (`Dockerfile`, `VERSION`, `.base_image_name`, optional `build-args.yaml`, optional `labels.yaml`, `settings/devcontainer.json`, optional `settings/description.yaml`).

## Adding or Updating a Base Image (`dev-containers/base/<name>/`)

- Create or edit `dev-containers/base/<name>/Dockerfile`:
  - Define build args (`USERNAME`, `USER_UID`, `USER_GID`, `NODE_VERSION`) and persist them via `ENV` so downstream final images inherit them automatically.
  - Copy `VERSION` to `/VERSION` before all `RUN` command.
  - Install base packages using `.scripts/apt-install.sh` (removing the script in the same `RUN` layer).
  - Copy `.scripts/pre-start.sh` to `/pre-start.sh` and run `.scripts/init-base.sh` (removing `init-base.sh` in the same `RUN` layer) to configure the user, `nvm`, **Cline**, and `/pre-start.sh` and copy `.scripts/prompt-run.sh` to `/usr/local/bin/prompt-run` (should `chmod 555 /usr/local/bin/prompt-run`).
  - `RUN` command with `/init-base.sh` run **should** contains `--mount=type=cache,target=/root/.npm` `RUN` argument.
- Ensure **Cline** is installed in every base image so all downstream final images inherit a ready-to-use agent runtime.
- Create or increment `dev-containers/base/<name>/VERSION`.
- Optionally add `build-args.yaml` with `KEY: VALUE` pairs passed to `docker build`.
- Optionally add `labels.yaml` with `KEY: VALUE` pairs attached as extra Docker image labels.

## Adding or Updating a Final Image (`dev-containers/final/<name>/`)

- Create `.base_image_name` containing the exact directory name of the parent image from `dev-containers/base/` (passed automatically as `BASE_IMAGE` build arg).
- Create or edit `Dockerfile`:
  - Start with `ARG BASE_IMAGE` and `FROM ${BASE_IMAGE}`.
  - Do NOT re-install `cline`, `nvm`, re-copy `/pre-start.sh` or re-copy `/usr/local/bin/prompt-run` — they are inherited from the base image.
  - Install language/tooling packages via `.scripts/apt-install.sh` (and remove `/apt-install.sh` in the same `RUN` layer).
  - Switch to the non-root user at the end with `USER ${USERNAME}` (inherited via `ENV` from the base image).
- Create or increment `VERSION`.
- Copy `VERSION` to `/VERSION` before all `RUN` command.
- Optionally add `labels.yaml` with `KEY: VALUE` pairs (for example, `go_version: "1.24.0"`); entries are attached as extra Docker image labels and automatically written to `settings/description.yaml` during `deploy`.
- Create `settings/devcontainer.json` with these mandatory rules:
  - `postCreateCommand` MUST invoke `/pre-start.sh` (e.g., `"postCreateCommand": "/pre-start.sh"`), otherwise Cline settings will not be initialized.
  - `runArgs` MUST include `"--env-file", ".devcontainer/.env"` so API keys and secrets are passed into the container.
  - Leave `image` as a placeholder; `make ai/sync/dev-container` populates it automatically from `dev-containers/final/tags.yaml`.
  - Use `dev-container-` prefix for all bind volumes, created in `mounts`.

## Build & Verification Targets

- Build base images only: `make agent-dev/dev-containers/base/build`
- Build final images only: `make agent-dev/dev-containers/final/build`
- Build, push all images, and update `tags.yaml`: `make agent-dev/dev-containers/deploy`
