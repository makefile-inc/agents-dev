---
name: dev-containers-maintainer
description: Maintain and build base, service, and final dev-container images inside `agents-dev`.
---

# Dev Container Image Maintenance

Guide for creating and updating images located under `dev-containers/`.

## Core Rules

- Build and publish every image inside `agents-dev` to keep environments reproducible without mutable external tags.
- Include a `VERSION` file with a semantic version (such as `0.1.0`) in each image folder and bump it on any change to `Dockerfile`, scripts, build arguments, or settings.
- Keep final images focused on language tools; place OS setup, user setup, Node/Cline runtime, and common bridge helpers in base images via `.scripts/`.

## Folder Structure

- `dev-containers/example.env` — template copied into target repositories as `.devcontainer/.env`.
- `dev-containers/.scripts/` — shared scripts copied into the Docker build context:
  - `apt-install.sh` — non-interactive `apt-get` installer with retry logic and cache cleanup.
  - `init-base.sh` — creates non-root user, VS Code folders, passwordless `sudo`, global `nvm` + `Node.js` + `cline`, and sets permissions on runtime scripts.
  - `pre-start.sh` — configures Cline auth and links skill folders during `postCreateCommand`.
  - `prompt-run.sh` — runs `cline` appending `.prompt-input.md` contents when present.
  - `start-uds-bridge.sh` — defines `start_uds_bridge` helper to forward a UNIX socket to `127.0.0.1:<port>` via `socat`.
  - `start-lite-llm-bridge.sh` — launches the UDS-to-TCP bridge for `/run/lite-llm/lite-llm.sock` on port `18878`.
- `dev-containers/base/<name>/` — base OS/runtime images for final dev containers or standalone host sidecar services (`Dockerfile`, `VERSION`, `.base_image_name`, optional `build-args.yaml` and `labels.yaml`).
- `dev-containers/final/<name>/` — project dev containers derived from a base image (`Dockerfile`, `VERSION`, `.base_image_name`, `settings/devcontainer.json`, optional `build-args.yaml`, `labels.yaml`, and `settings/description.yaml`).

## Base & Service Images (`dev-containers/base/<name>/`)

Base directories hold two image kinds:
1. **Runtime base images** (e.g., `bookworm`) used as parents for `final/` images.
2. **Standalone service images** (e.g., `lite-llm`) run via Docker Compose on the host without `final/` children.

Requirements for all `base/` images:
- Create `.base_image_name` with the upstream parent image reference (passed as `BASE_IMAGE`).
- Create or bump `VERSION` and copy it to `/VERSION` before `RUN` steps.
- Add optional `build-args.yaml` and `labels.yaml` maps as needed.

Additional requirements for **runtime base images** (not required for standalone service images):
- Define `NODE_VERSION` and `CLINE_VERSION` in `build-args.yaml`, and persist `USERNAME`, `USER_UID`, `USER_GID`, and `NODE_VERSION` via `ENV` in `Dockerfile`.
- Install required packages (`ca-certificates`, `curl`, `git`, `sudo`, `openssh-client`, `ripgrep`, `fd-find`, `tree`, `socat`, `yq`, `jq`) using `.scripts/apt-install.sh` and remove the script in the same layer.
- Copy `.scripts/pre-start.sh`, `.scripts/start-uds-bridge.sh`, and `.scripts/start-lite-llm-bridge.sh` to `/` (`chmod 555`), copy `.scripts/prompt-run.sh` to `/usr/local/bin/prompt-run` (`chmod 555`), and run `/init-base.sh` with `--mount=type=cache,target=/root/.npm` before deleting it.

## Final Images (`dev-containers/final/<name>/`)

- Set `.base_image_name` to the parent folder name from `dev-containers/base/`.
- Start `Dockerfile` with `ARG BASE_IMAGE` and `FROM ${BASE_IMAGE}`, copy `VERSION` to `/VERSION`, install language tools via `.scripts/apt-install.sh`, and end with `USER ${USERNAME}`.
- Do not reinstall `cline`, `nvm`, or base scripts already provided by the runtime base image; only add container-specific bridge scripts (e.g., `start-go-mod-proxy-bridge.sh`) if needed.
- Configure `settings/devcontainer.json`:
  - Leave `image` as a placeholder for `make ai/sync/dev-container`.
  - Include `"--env-file", "${localWorkspaceFolder}/.devcontainer/.env"` in `runArgs`.
  - Run `/pre-start.sh` in `postCreateCommand`.
  - Run `/start-lite-llm-bridge.sh` (chained with any image-specific bridge scripts) in `postStartCommand`.
  - Create host socket directories (`~/.lite-llm/socket`, etc.) with `0700` permissions in `initializeCommand` and bind-mount them under `/run/`.
  - Prefix named Docker volumes in `mounts` with `dev-container-`.

## Build Commands

- Build base/service images: `make agent-dev/dev-containers/base/build`
- Build final images: `make agent-dev/dev-containers/final/build`
- Build, push, and update `tags.yaml`: `make agent-dev/dev-containers/deploy`
