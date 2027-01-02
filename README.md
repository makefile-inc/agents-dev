# agents-dev

Dev containers and agents skills initializations/upgrades for your repositories
with our own agents suits or external skills. 

## Dependencies

Uses https://github.com/makefile-inc/common

Please [show](https://github.com/makefile-inc/common#dependencies) for install deps. 

## Install

### Manual

You can copy all files in your own repo (for example in subdir `makefile-agents`) 
and include in root Makefile in the next way:

```Makefile
include $(CURDIR)/makefile-agents/include.mk.full.inc
```

### As submodule

Add submodule:

```bash
git submodule add git@github.com:makefile-inc/agents-dev.git makefile-agents
```

Checkout to target version:

```bash
pushd .
cd makefile-agents
git fetch -a && git checkout v0.15.0
git submodule update --recursive --init 
popd
```

Include in root Makefile:

- if you already using https://github.com/makefile-inc/common (or another makefile.inc uses `common`) youse your own version:

```Makefile
include $(CURDIR)/makefile-common/include.mk.inc
include $(CURDIR)/makefile-agents/include.mk.inc
```

- if you will use only `makefile-inc/agents-dev` you can include `common` from `agents-dev`: 

```Makefile
include $(CURDIR)/makefile-agents/include.mk.full.inc
```

**WARNING! If you use submodule and github actions, add to checkout action checkout submodules `submodules: "recursive"`, like:**
```yaml
...
    steps:
      - &checkout_step
        name: Checkout
        uses: actions/checkout@v6.0.2
        with:
          fetch-depth: 0
          submodules: "recursive"
          ref: ${{ github.event.pull_request.head.sha }}
...
```

## Update as submodule

**Warning!** All `sync` target try to upgrade submodule to latest.
If you install `agents-dev` without git submodule please add on top of your `Makefile`:
```Makefile
export AGENTS_IS_NO_SUBMODULE=true
```

to prevent fail sync operations.

```bash
make common/git/submodule/upgrade SUBMODULE_DIR="makefile-agents" CHECKOUT_TO="v0.15.0"
```

or to latest tag:

```bash
make common/git/submodule/upgrade/latest SUBMODULE_DIR="makefile-agents"
```

or to latest tag with auto find submodule dir:

```bash
make ai/module/upgrade
```

or manually:

```bash
pushd .
cd makefile-agents
git fetch -a && git checkout v0.15.0
git submodule update --recursive
popd
```

## Post install/update

Please add to `.gitignore` all entries from this repository `.gitignore`.

and run `make common/git/check/gitignore GITIGNORES_WITH_REQUIRED_RULES=makefile-common/.gitignore,makefile-agents/.gitignore`.

Because targets generate some files which do not commit to git repo.

**Warning!** All `sync` targets check `.gitignore` with found `agents-dev` dir `.gitignore` to prevent 
any leaks agents data and agents secrets in your repository.

### Help target customize

By default, run `make` or `make help` output all libraries targets (includes `makefile-common`).

For comfortable help output, we recommend add to your `Makefile` next lines after include `makefile-agents`
(replace `YOUR PROJECT NAME` to you name of project):

```Makefile
include $(CURDIR)/makefile-agents/include.mk.full.inc

HELP_LIBRARIES_FIRST := true
export HELP_LIBRARIES_FIRST

HELP_LIBRARIES_OUT := $(__INC_MK_AI_ROOT_INC_DIR)
export HELP_LIBRARIES_OUT

##@ YOUR PROJECT NAME
```

This lines enable output help targets of `makefile-agents` first, after it will output targets
from your `Makefile` for comfortable reading help message.

See more section [Customize output help in our project](https://github.com/makefile-inc/common#customize-output-help-in-our-project) for more information.

## Usage

The main goal of this module is to give you a pre-configured **dev container** for safely running AI agents inside an isolated container, along with ready-to-use **skills suits** and curated **external skills** that you can plug into any repository with minimal configuration and keep up-to-date with a single command.

Base suits and external skills described in [README.md](./skills/README.md).

### Step 0. If agents-dev placed as submodule of another module

If you use submodule, contains `agents-dev` submodule, you can use `agents-dev` from this module.

For example, if you use `lib-bash` submodule, contains `agents-dev` submodule in `makefile-agents` subdir,

just place in top of your `Makefile` (before include parent submodule) path to `agents-dev` dir in `AI_AGENTS_IN_SUBMODULE`, like:
```Makefile
AI_AGENTS_IN_SUBMODULE = $(CURDIR)/lib-bash/makefile-agents

include $(CURDIR)/lib-bash/include.mk.full.inc

...
```

**Warning!** In this case, sync targets not upgrade your parent module. You need upgrade your parent module
before call `make ai/sync`

### Step 1. Create `.ai-agents.yaml`

Create `.ai-agents.yaml` in the root of your repository:

```yaml
suit: storm
custom_skills:
  - external/anthropic/skills/pdf
  - external/superpowers/skills/brainstorming
```

### Step 2. Choose a base `suit`

Base suits are predefined skill bundles maintained in this repository. A suit can include a set of skills and optionally bind a pre-built dev container image.

- List available base suits:
   ```bash
   make ai/ls/suits
   ```
- Set the chosen suit name in `.ai-agents.yaml` under the `suit` key (leave empty or omit if you do not need a base suit or dev container).

### Step 3. Add external skills (`custom_skills`)

We curate and regularly update useful skills from external repositories (`skills/external`).

- List available external repositories and their `custom_skills` path templates:
   ```bash
   make ai/ls/external
   ```
  **WARNING** Skills packages with kind `aggregator` does not contains skills itself, only aggregation links to another
  repositories with skills.
- Add relative paths to specific skills (or whole skill directories containing `SKILL.md`) into `.ai-agents.yaml` under `custom_skills`.

### Step 4. Sync dev container and skills

Run sync in your repository root:

```bash
make ai/sync
```

*(You can also sync separately with `make ai/sync/dev-container` or `make ai/sync/skills`.)*

What happens during `sync`:
- **Submodule self-upgrade:** automatically upgrades the `agents-dev` submodule to the latest tag (unless `AGENTS_IS_NO_SUBMODULE=true` is exported).
- **`.gitignore` safety check:** verifies that your root `.gitignore` contains all rules from `agents-dev/.gitignore`. This is critical to prevent accidentally committing local agent state, `.devcontainer/.env` secrets, or synced files into git.
- **Skills installation:** resolves and copies selected suit skills and `custom_skills` into `.agents/skills/`, removing obsolete managed skills that are no longer listed in `.ai-agents.yaml`.
- **Cline rules generation:** generates `.clinerules/agents-dev.md` indexing all active skills in `.agents/skills/` (with their `name` and `description` metadata) so Cline automatically discovers and applies them without manual `@` mentions, while preserving any custom `.clinerules/*.md` files you add.
- **Dev container setup:** copies: 
  - `settings/devcontainer.json` into `.devcontainer/devcontainer.json` with the pinned final image tag and creates 
  - `.devcontainer/.env` from `dev-containers/example.env` if it does not exist yet
  - `settings/description.yaml` into `.devcontainer/description.yaml` - file with current versions and none-hashed image tags for observe.

### Step 5. Add your own local project skills (optional)

You can safely create and keep custom project-specific skills directly inside `.agents/skills/<your-skill-name>/SKILL.md`.

During `make ai/sync/skills`, only obsolete skills that belong to `agents-dev` are cleaned up — your own local skills inside `.agents/skills/` remain untouched.

If you need guidelines or best practices on writing `SKILL.md` files, refer to `<agents-dev-dir>/skills/external/skills_docs` (e.g., `makefile-agents/skills/external/skills_docs`).

### Step 6. Configure `.env` and run the dev container (VS Code example)

Our final dev container images are built and maintained by us and already include **Cline** and all required development tools out of the box.

- Open `.devcontainer/.env` and fill in your API keys and configuration variables according to the inline comments.
   - If `.devcontainer/.env` was accidentally deleted, you can restore it by running `make ai/sync/dev-container` or inspect the reference comments in `<agents-dev-dir>/dev-containers/example.env`.
- Open your repository in **VS Code** with the **Dev Containers** extension installed:
   - Press `Ctrl+Shift+P` (or `Cmd+Shift+P` on macOS).
   - Run **Dev Containers: Reopen in Container**.
   - VS Code will pull the pre-built image, mount `.devcontainer/.env`, and automatically configure Cline on container startup.

**WARNING!** If you change `.devcontainer/.env` or sync new dev container you should re-run dev container via:
- Press `Ctrl+Shift+P` (or `Cmd+Shift+P` on macOS).
- Run **Dev Containers: Rebuild container** or **Dev Containers: Rebuild container without cache**.

### Optional: Local LiteLLM Proxy via UNIX Socket

All dev containers mount `${HOME}/.lite-llm/socket` to `/run/lite-llm` and automatically start a local bridge to `http://127.0.0.1:18878/v1` via `/start-lite-llm-bridge.sh` when `lite-llm.sock` is present. This lets containers reach a local or LAN LLM server without exposing host TCP ports or modifying `devcontainer.json`.

1. Create the host directory with `0700` permissions and save `~/.lite-llm/config.yaml` and `~/.lite-llm/docker-compose.yaml`:
  ```bash 
  mkdir -p -m 0700 "${HOME}/.lite-llm/socket"
  ```

- `~/.lite-llm/docker-compose.yaml`:
```yaml
name: "${COMPOSE_LITE_LLM_PROJECT:-lite-llm}"

services:
  init:
    image: busybox:stable-musl
    container_name: local-lite-llm-init
    user: "0:0"
    read_only: true
    cap_drop:
      - ALL
    cap_add:
      - CHOWN
    security_opt:
      - "no-new-privileges:true"
    command: ["sh", "-c", "chown -R 65534:65534 /sock"]
    volumes:
      - type: bind
        source: "${LITELLM_SOCK_DIR:-${HOME}/.lite-llm/socket}"
        target: /sock

  gateway:
    image: <YOUR_LITELLM_IMAGE>
    read_only: true
    container_name: local-lite-llm
    cap_drop:
      - ALL
    security_opt:
      - "no-new-privileges:true"
    tmpfs:
      - /tmp:rw,noexec,nosuid,size=64m
    depends_on:
      init:
        condition: service_completed_successfully
    user: "65534:65534"
    environment:
      HOME: /tmp
    volumes:
      - type: bind
        source: "${LITELLM_SOCK_DIR:-${HOME}/.lite-llm/socket}"
        target: /sock
      - type: bind
        source: "${LITELLM_CONFIG_FILE:-${HOME}/.lite-llm/config.yaml}"
        target: /config/config.yaml:ro
```

- `~/.lite-llm/config.yaml`:
  - base:
    ```yaml
    model_list:
      - model_name: coder-fast
        litellm_params:
          model: openai/your-model-name
          api_base: <GPU_SERVER_URL>/v1
          api_key: dummy

    litellm_settings:
      drop_params: true
      request_timeout: 600
    ```
  - with fallback:
    ```yaml
    model_list:
      - model_name: coder-fast
        litellm_params:
          model: openai/your-fast-model
          api_base: <GPU_SERVER_URL>/v1
          api_key: dummy

      - model_name: coder-reasoning
        litellm_params:
          model: openai/your-reasoning-model
          api_base: <GPU_SERVER_URL>/v1
          api_key: dummy

      - model_name: coder-fallback
        litellm_params:
          model: deepseek/deepseek-chat
          api_key: os.environ/FALLBACK_API_KEY

    router_settings:
      routing_strategy: simple-shuffle
      num_retries: 2
      timeout: 600
      fallbacks:
        - coder-fast:
            - coder-fallback
        - coder-reasoning:
            - coder-fallback

    litellm_settings:
      drop_params: true
      request_timeout: 600
    ```

2. Start the proxy on your host (pass your host `UID`/`GID` so the socket directory stays owned by you):
```bash
docker compose -f "${HOME}/.lite-llm/docker-compose.yaml" up -d
```

3. Configure `.devcontainer/.env` to point Cline at the local socket bridge:
```
CLINE_PROVIDER=openai-compatible
CLINE_API_KEY=dummy
CLINE_MODEL=coder-fast
CLINE_BASE_URL=http://127.0.0.1:18878/v1
```

### Optional: Local Go Module Proxy for `go` Dev Container

The `go` dev container configures `GOPROXY` as:
`http://127.0.0.1:18877,file:///host-gomodcache,https://golang.org,direct`

To share a writable Go module cache safely between your host machine and dev containers without opening any host TCP ports or breaking file ownership in `~/go/pkg/mod`, you can run a hardened local `goproxy` exposed exclusively via a UNIX socket.

1. Create host directories with restricted permissions (`0700`) and save `~/.go-mod-proxy/docker-compose.yaml`:

```bash
mkdir -p -m 0700 "${HOME}/.go-mod-proxy/socket" "${HOME}/go/pkg/mod"
```

```yaml
# ~/.go-mod-proxy/docker-compose.yaml
name: local-gomod-proxy

services:
  goproxy-init:
    image: busybox:stable-musl
    container_name: local-goproxy-init
    user: "0:0"
    read_only: true
    cap_drop:
      - ALL
    cap_add:
      - CHOWN
    security_opt:
      - "no-new-privileges:true"
    command:
      - sh
      - -c
      - |
        chown -R "${UID:-1000}:${GID:-1000}" /sock
    volumes:
      - type: bind
        source: "${GOPROXY_SOCK_DIR:-${HOME}/.go-mod-proxy/socket}"
        target: /sock

  goproxy:
    image: goproxy/goproxy:latest
    container_name: local-goproxy
    restart: unless-stopped
    depends_on:
      goproxy-init:
        condition: service_completed_successfully
    user: "${UID:-1000}:${GID:-1000}"
    read_only: true
    cap_drop:
      - ALL
    security_opt:
      - "no-new-privileges:true"
    tmpfs:
      - /tmp:rw,noexec,nosuid,size=64m
    environment:
      GOPROXY: "${UPSTREAM_GOPROXY:-https://golang.org,direct}"
      GOMODCACHE: /go/pkg/mod
    volumes:
      - type: bind
        source: "${HOST_GOMODCACHE:-${HOME}/go/pkg/mod}"
        target: /go/pkg/mod

  goproxy-socket:
    image: alpine/socat:latest
    container_name: local-goproxy-socket
    restart: unless-stopped
    depends_on:
      goproxy-init:
        condition: service_completed_successfully
      goproxy:
        condition: service_started
    network_mode: "service:goproxy"
    user: "${UID:-1000}:${GID:-1000}"
    read_only: true
    cap_drop:
      - ALL
    security_opt:
      - no-new-privileges:true
    command:
      - "UNIX-LISTEN:/sock/proxy.sock,fork,reuseaddr,unlink-early,mode=0666"
      - "TCP:127.0.0.1:8081"
    volumes:
      - type: bind
        source: "${GOPROXY_SOCK_DIR:-${HOME}/.go-mod-proxy/socket}"
        target: /sock

```

2. Start the proxy on your host (pass your host `UID`/`GID` so cached files in `~/go/pkg/mod` stay owned by you; optionally override `HOST_GOMODCACHE` if your module cache is stored elsewhere):

```bash
UID="$(id -u)" GID="$(id -g)" docker compose -f "${HOME}/.go-mod-proxy/docker-compose.yaml" up -d
```

If the proxy is not running, the dev container automatically falls back to the read-only host cache mount (`/host-gomodcache`) and then to `https://golang.org,direct`.


### Step 7. Run Cline inside the dev container

Once the container is running, `/pre-start.sh` has already initialized the Cline CLI configuration inside the container (`~/.cline`) using the variables from `.devcontainer/.env`.

#### Using Cline via terminal (recommended)

Open the integrated terminal inside VS Code (`Ctrl + ~` or **Terminal > New Terminal**) and start working directly inside the isolated container:

- **Start an interactive session:**
  ```bash
  cline
  ```
  Use the `Plan` mode first to explore the codebase and agree on an implementation plan, then switch to `Act` mode to apply changes and run commands.

- **Run a one-shot task in Plan mode:**
  ```bash
  cline -p "Analyze the repository structure and propose a plan for <your-task>"
  ```

- **Run autonomously with auto-approve (`-y` / `--yolo`):**
  Because the dev container isolates your host system, you can safely let Cline read files, edit code, and run tests without manual confirmation prompts:
  ```bash
  # Execute a task autonomously in Act mode
  cline -y "Fix failing unit tests in @pkg/ and verify with go test ./..."

  # Combine auto-approve with a skill for end-to-end execution
  cline -y "Follow @.agents/skills/go-suit/ rules to implement <feature> and run linters"
  ```

- **Use installed skills from `.agents/skills/` (automatic or explicit):**
  During `make ai/sync`, `agents-dev` generates `.clinerules/agents-dev.md` containing an index of all active skills in `.agents/skills/`. Cline automatically reads these rules and activates matching skills based on your task description, or you can reference them explicitly with `@` mentions:
  ```bash
  # Automatic discovery: Cline reads .clinerules/agents-dev.md and activates matching skills on its own
  cline -p "Design a new caching layer for @src/ and write unit tests"

  # Load ALL installed skills in .agents/skills/ into context at once (best when using a focused suit)
  cline -p "Follow all conventions and workflows from @.agents/skills/ to implement <feature>"

  # Explicitly pin a specific skill or sub-suite
  cline -p "Follow @.agents/skills/brainstorming/SKILL.md to design a new caching layer for @src/"
  ```
- Also you can use `cline` wrapper `prompt-run`. This wrapper:
  - pass all arguments passed to `prompt-run` passed to cline
  - if `.prompt-input.md` file is not empty pass prompt from `.prompt-input.md` as last cline arg

  Need for write prompt in IDE, not in terminal.

**WARNING: VS Code extension vs. CLI authentication & host isolation**
- **Host `~/.cline` is NOT mounted:** By default, the dev container does **not** mount `~/.cline` from your host machine. The container uses its own isolated configuration initialized via `.devcontainer/.env` and `/pre-start.sh`, so your host credentials and global state remain untouched.
- **Why the dev container is still essential:** The dev container isolates file system writes, shell command execution, installed toolchains, and environment scope from your host OS—allowing you to safely use Cline's auto-approve features (`-y` / `--yolo`) without risking your local machine.
- **Bypassing the VS Code UI sign-in screen:** The Cline CLI (`~/.cline`) and the VS Code extension (`globalStorage/saoudrizwan.claude-dev`) store secrets separately. If you open the Cline sidebar in VS Code and see a login prompt despite having configured `.devcontainer/.env`, click **"Bring my own API key"** (or the back arrow `←` on the sign-in card), select your provider (e.g., `DeepSeek`), and paste your API key once—it will be persisted across container rebuilds in the `dev-container-cline-storage` Docker volume.


## Pre-definitions

Includes contain some variables and make definitions.

### Variables

Now includes files in `common` repo, and not contains predefined variables in this repo.

### Utils bash-functions includes

Next definitions add bash functions definitions, which can cal in one line bash targets, like:
```Makefile
_test/echo:
	@${INCLUDE_AGENTS} \
	...
```

**WARNING! When use definition you SHOULD use `\` in the end of line for prevent break one-line script!**

Next definitions can be included multiple times because sh redeclare function without error.

- `INCLUDE_AGENTS` - add next sh functions:
  - `ai_settings_extract_suit_name` - extract base suit name from AI settings YAML file.

    Validates the settings file and prints the trimmed `suit` value to stdout 
    
    (empty string if `suit` is null or empty). 
    
    Diagnostics are written to stderr. 
    
    Returns `0` on success, `1` on error.

    Arguments:
    - `$1` - path to AI settings YAML file. Required.

  - `ai_validate_base_skill_name` - validate base skill suit name.

    Ensures the base skill suit name is non-empty, contains no `/`, and is not in the forbidden list. 
    
    Diagnostics are written to stderr. 
    
    Returns `0` on success, `1` on error.

    Arguments:
    - `$1` - base skill suit name. Required.

  - `ai_validate_custom_skill_path` - validate custom skill relative path.

    Ensures the custom skill path is non-empty, relative (no leading `/`), and contains no `..`. 
    
    Diagnostics are written to stderr. 
    
    Returns `0` on success, `1` on error.

    Arguments:
    - `$1` - relative path to custom skill or skill suit. 
    
      Required.

  - `ai_sync_dev_container` - sync `devcontainer.json` and `.env` and `description.yaml` into project.

    Copies `settings/devcontainer.json` for the specified dev container, updates its `image` field with the target tag, 
    
    and initializes `.env` from example if missing. 
    
    Skips execution with a warning if dev container name is empty or null. 
    
    Diagnostics are written to stderr. 
    
    Returns `0` on success, `1` on error.

    Arguments:
    - `$1` - dev container name. 
    
      Required.
    - `$2` - base suit name (used for warning logs). 
      
      Optional.

  - `ai_sync_skills` - sync AI skills from source suits/paths into destination directory.

    Copies resolved skill directories (dereferencing symlinks within source root) 
    
    into destination and removes obsolete managed skills while preserving unmanaged local skills. 
    
    Diagnostics are written to stderr. 
    
    Returns `0` on success, `1` on error.

    **WARNING!** First argument must be the name of an indexed Bash array (passed by nameref); 
    do not call inside a subshell if expecting parent scope side effects.

    Arguments:
    - `$1` - name of Bash array variable containing skill suit names or relative paths. 
    
      Required.
    - `$2` - path to source skills root directory. 
    
      Required.
    - `$3` - path to destination skills directory. 
    
      Required.

  - `ai_ls_suits` - list available base AI skills suits to stdout.

    Prints available base suit names and their `README` / `README.md` descriptions to stdout, skipping forbidden directories. 
    
    Diagnostics are written to stderr. 
    
    Returns `0` on success, `1` on error.

    Arguments:
    - `$1` - path to source skills root directory. 
    
      Required.

  - `ai_ls_external` - list synced external AI skills repositories to stdout.

    Reads repository metadata and sync state YAML files and prints: 
    - repository keys 
    - kind, 
    - `custom_skills` path hint
    - description, 
    - source URL, commit hash, 
    - and UTC timestamps to stdout. 
    
    Diagnostics are written to stderr. 
    
    Returns `0` on success, `1` on error.

    Arguments:
    - `$1` - path to external repositories YAML configuration file. 
    
      Required.
    - `$2` - path to external repositories sync state YAML file. 
    
      Required.

    Example:
    ```Makefile
    include *.mk

    _test/ai-sync:
    	@\${INCLUDE_AGENTS} \
    	declare -a skills=("base-go"); \
    	ai_sync_skills "skills" "./skills" "./.agents/skills"
    ```
  - `ai_sync_clinerules` - generate `.clinerules/agents-dev.md` index from synced `SKILL.md` files.

    Scans the destination skills directory for `SKILL.md` files, extracts `name` and `description` from their YAML frontmatter, and writes a managed Cline rules file while preserving user-defined `.clinerules/*.md` files.

    Returns `0` on success, `1` on error.

    Arguments:
    - `$1` - path to synced skills directory (relative path recommended, e.g., `.agents/skills`).

      Required.
    - `$2` - path to destination `.clinerules` directory (defaults to `.clinerules`).

      Optional.

## Targets

### Description

### Dev container

Prepare and sync `vscode` dev container for repo.

- `ai/sync/dev-container` - init/sync agents dev container in project.

  Params:
  - `$(CURDIR)/.ai-agents.yaml` - configuration file specifying `suit` and `custom_skills`. 
  
    **File should created before run target!**
- `ai/cleanup/dev-container` - remove dev container settings from project.

### Agents skills

Prepare and sync skills for repo.

- `ai/sync/skills` - init/sync agents skills in project.
    
    Params:
    - `$(CURDIR)/.ai-agents.yaml` - configuration file specifying `suit` and `custom_skills`. 
  
      **File should created before run target!**
- `ai/sync` - init/sync both agents dev container and skills in project.
    
    Params:
    - `$(CURDIR)/.ai-agents.yaml` - configuration file specifying `suit` and `custom_skills`. 
  
      **File should created before run target!**
- `ai/ls/suits` - list available base AI skills suits.
- `ai/ls/external` - list available synced external AI skills repositories.
- `ai/ls` - list all available base suits and external AI skills repositories.
- `ai/cleanup/skills` - remove `.agents/skills` directory and managed `.clinerules/agents-dev.md` file from project.

## Development

This section describes how to maintain and extend the `agents-dev` repository itself.

### Dev container images

The goal of `dev-containers/` is to build and publish all dev container images ourselves with a complete, ready-to-use toolset so end users can start working in "one click" without relying on third-party base images.

Directory structure:
```text
dev-containers/
├── example.env                  # Reference .env template copied to projects on sync
├── .scripts/                    # Shared setup scripts copied into build context before build
│   └── apt-install.sh           # Utils script for install apt packages with apt initialization and cleanup
│   └── init-base.sh             # Initializes base images (install base apt packages, prepare directories, install node and cline)
│   └── pre-start.sh             # Initializes Cline settings inside the container
│   └── prompt-run.sh            # Cline wrapper to run cline cli with prompt from .prompt-input.md
│   └── start-uds-bridge.sh      # Defines `start_uds_bridge` to forward a UNIX socket to `127.0.0.1:<port>` via socat.
|  `└── start-lite-llm-bridge.sh # Starts the UDS bridge for `/run/lite-llm/lite-llm.sock` on port `18878`.
├── base/                       # Base OS/runtime images
│   ├── tags.yaml               # Auto-updated map of built base image tags
│   └── <base-name>/
│       ├── Dockerfile
|       ├── .base_image_name    # Name of the base image for base image
│       ├── VERSION             # Required image version (e.g., 0.1.0)
│       └── build-args.yaml     # Optional build arguments
│       └── labels.yaml         # Optional extra image labels (key: value)
└── final/                      # Final project-ready images built on top of base images
    ├── tags.yaml               # Auto-updated map of built final image tags
    └── <final-name>/
        ├── Dockerfile
        ├── VERSION             # Required image version (e.g., 0.1.0)
        ├── .base_image_name    # Name of the base image directory from base/
        ├── build-args.yaml     # Optional build arguments
        └── labels.yaml         # Optional extra image labels (key: value)
        └── settings/
            └── devcontainer.json # Dev container settings for run
            └── description.yaml  # Description with versions and none-hashed tags for observe current image 
```

#### Base

We intentionally build our own base images so builds are reproducible and do not depend on external mutable tags.

Requirements for every image under `dev-containers/base/<name>/`:
- please set base image for base into file `.base_image_name`. This image passed as `BASE_IMAGE` build arg during build
- prepare `build-args.yaml`, this file **should** contains `NODE_VERSION` arg and `CLINE_VERSION` for base images for final, otherwise `init-base.sh` will fail.
- **`labels.yaml` (optional):** YAML key-value map of extra image labels (for example, `go_version: "1.24.0"`). Its entries are added to the Docker image labels and copied into `settings/description.yaml` during deploy.
  **Automatic build-arg labels:** all key-value pairs defined in `build-args.yaml` are automatically added to the Docker image labels and copied into `settings/description.yaml` with the `github.com/makefile-inc/agents-dev/build-arg/<ARG_NAME>` prefix.
- **labels.yaml (optional):** YAML key-value map of extra image labels (for example, `custom_label: "value"`). Its entries are added to the Docker image labels (and can override auto-generated build-arg labels) and copied into `settings/description.yaml` during deploy.
- **`VERSION` file is required:** must contain a semantic version (e.g., `0.1.0`). Always increment `VERSION` when modifying the `Dockerfile` or scripts.
- the base `Dockerfile` defines ENV variables: 
  - `USERNAME`
  - `USER_UID`
  - `USER_GID`
  - `NODE_VERSION` 

  Otherwise `init-base.sh` will fail.
- installs system packages (for apt-based can use `.scripts/apt-install.sh`), Required packages:
  - `ca-certificates`
  - `curl` (needs for install `Node.js`)
  - `git`
  - `sudo`
  - `openssh-client`
  - `ripgrep`
  - `fd-find`
  - `tree`
  - `socat`
  - `yq`
  - `jq`
- copies `.scripts/init-base.sh` to `/init-base.sh`, runs `/init-base.sh` and remove `/init-base.sh`
  `/init-base.sh`:
  - prepare `vscode` home.
  - install `Node.js` and `Cline` as root and link to `/usr/local/bin`
- `RUN` docker command with run `/init-base.sh` should contains `--mount=type=cache,target=/root/.npm` `RUN` argument
  for prevent save `npm` cache to image 
- copies: 
  - `.scripts/pre-start.sh` to `/pre-start.sh` and chmod to `555`
  - `./.scripts/start-uds-bridge.sh` to `/start-uds-bridge.sh` and chmod to `555`
  - `./.scripts/start-lite-llm-bridge.sh` to `/start-lite-llm-bridge.sh` and chmod to `555`

#### Final

Final images extend base images with language toolchains, linters, CLIs, and project utilities.

Requirements for every image under `dev-containers/final/<name>/`:
- **`.base_image_name` file:** must contain the directory name of the parent image from `dev-containers/base/` (passed as `BASE_IMAGE` build arg during build).
- **`VERSION` file is required:** always increment `VERSION` on any change.
- **Shared `.scripts/` directory:** before `docker build`, the entire `dev-containers/.scripts/` directory is copied into the image build context so `Dockerfile` can copy and use scripts from `.scripts/` (such as `pre-start.sh`).
- prepare `build-args.yaml` if final image needs additional docker build args
  **Automatic build-arg labels:** all key-value pairs defined in `build-args.yaml` are automatically added to the Docker image labels and copied into `settings/description.yaml` with the `github.com/makefile-inc/agents-dev/build-arg/<ARG_NAME>` prefix.
- **`labels.yaml` (optional):** YAML key-value map of extra image labels (for example, `go_version: "1.24.0"`). Its entries are added to the Docker image labels and copied into `settings/description.yaml` during deploy.
- **`settings/devcontainer.json`:** must be placed inside `<final-name>/settings/devcontainer.json`. The `image` field is populated automatically from `dev-containers/final/tags.yaml` when a user runs `make ai/sync/dev-container`.
- `settings/description.yaml` - copies to `.devcontainer/description.yaml` when a user runs `make ai/sync/dev-container`
- **Mandatory `devcontainer.json` settings:**
  - `postCreateCommand` **must** invoke `pre-start.sh` (e.g., `"postCreateCommand": "/pre-start.sh"`), otherwise Cline configuration will not be initialized.
  - `runArgs` **must** include `"--env-file", ".devcontainer/.env"` so environment variables and API secrets are passed into the container.
  - `postStartCommand` running `/start-lite-llm-bridge.sh` (chained with any image-specific bridge scripts like `/start-go-mod-proxy-bridge.sh`).
  - `initializeCommand` creating host socket directories (`~/.lite-llm/socket`) with `0700` permissions, mounted under `/run/`.

#### Build & Deploy targets

- `agent-dev/dev-containers/base/build` - build all base images from `dev-containers/base/`.
- `agent-dev/dev-containers/final/build` - build all final images from `dev-containers/final/` using tags from `dev-containers/base/tags.yaml`.
   
  Params:
  - `BUILD_ONLY`=*IMAGES_LIST* - comma separated names of final images for deploy. 
       
    Optional.
- `agent-dev/dev-containers/deploy` - build and push all base and final images to the registry and update `tags.yaml` files.
  
  Params:
  - `BUILD_ONLY`=*IMAGES_LIST* - comma separated names of final images for deploy. 
          
    **Warning** If param passed base images will not rebuild!

    Optional.

### Skills

#### Add suits

Base suits live as directories under `skills/<suit-name>/` (each containing a `README.md` description and skill subdirectories with `SKILL.md`) and are registered in `.agents-bases.yaml`:

```yaml
go-dev:
  dev_container: go-dev
  skills:
    - common-suit
    - go-suit
```

Checklist for adding a new suit:
- **Skills dir prefix:** - every skill dir should have prefix `SUIT_NAME`, for example `lib-bash-consumer` for `lib-bash` suit
- **Register in `.agents-bases.yaml`:** add the suit key with its `skills` list and optional `dev_container` name.
- **Prepare final dev container image:** if the suit requires a dedicated environment, add it under `dev-containers/final/<dev_container>/` and deploy it.
- **Compose suits:** a suit in `.agents-bases.yaml` can reference multiple skill directories from `skills/` to form a composite bundle.
  
  **WARNING!** We do not support recursive base skills. You **should** add every base skill to list in each suit!
- **Use symlinks to `external/` skills:** inside `skills/<suit-name>/`, you can create relative symlinks pointing to skills in `skills/external/<repo>/...` so external skills are included automatically without duplicating files.
- **Add README:** add `README` file to suit dir `skills/SUIT_NAME/README` for show description in `ai/ls` and `ai/ls/suits` targets.
  Describe (in short) every skill.
- **Skills dir prefix:** every custom skill directory created inside a suit must have the `SUIT_NAME-` prefix (for example, `go-project-workflow` inside `skills/go/`). Relative symlinks pointing to `skills/external/` should keep the original external skill directory name so it matches the `name` field in `SKILL.md`.

#### Add and sync external

We do **not** store external skill repositories as git submodules:
- Submodules add heavy `.git` metadata and complicate cloning/updating for end users who include `agents-dev` itself as a submodule.
- Instead, external repositories are declared in `skills/external/repos.yaml`, cloned shallowly (`--depth 1`) with `.git` stripped, and tracked via `skills/external/.repos.stat.yaml` (`commit`, `commit_date`, and `sync_date` in UTC).
- A scheduled GitHub Actions workflow runs `agent-dev/external-skills/sync` via `common/github/upgrade-with-pr`, automatically checking remote `HEAD` hashes (`git ls-remote`), updating changed repositories, and opening/commenting on a pull request.

##### External sync definitions (`02-external-define.mk`)

- `INCLUDE_EXTERNAL_SKILLS` - add next sh functions:
  - `ai_sync_external_repos` - synchronize external AI skills repositories from YAML config.

    Validates the repositories config and state YAML files, checks remote `HEAD` commits via `git ls-remote` to skip unchanged repositories, clones updated repositories, replaces destination directories, updates state metadata (`commit`, `commit_date`, `sync_date` in UTC), and removes obsolete directories and state entries.

    Diagnostics are written to stderr.

    Returns `0` on success, `1` on error.

    Arguments:
    - `$1` - path to external repositories YAML configuration file.

      Required.
    - `$2` - path to external repositories sync state YAML file.

      Required.
    - `$3` - destination directory path for cloned external skill repositories.

      Required.
    - `$4` - temporary directory path used during repository cloning.

      Required.

    Example:
    ```Makefile
    include *.mk

    _test/sync-external:
    	@\${INCLUDE_EXTERNAL_SKILLS} \
    	ai_sync_external_repos "./skills/external/repos.yaml" "./skills/external/.repos.stat.yaml" "./skills/external" "./.tmp-ai-sync"
    ```

##### External sync targets (`external.mk`)

- `agent-dev/external-skills/sync` - clone and update external skills repositories into `skills/external` based on `skills/external/repos.yaml`, update `skills/external/.repos.stat.yaml`, and clean up the temporary directory afterwards.

  Params:
  - `$(__EXTERNAL_REPOS_FILE)` - YAML config with external repositories metadata (by default `skills/external/repos.yaml`).

- `agent-dev/cleanup/tmp` - remove temporary AI sync directory (`.tmp-ai-sync`).

