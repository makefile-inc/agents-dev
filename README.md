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
git fetch -a && git checkout v0.1.0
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
make common/git/submodule/upgrade SUBMODULE_DIR="makefile-agents" CHECKOUT_TO="v0.1.0"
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
git fetch -a && git checkout v0.1.0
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

  - `ai_sync_dev_container` - sync `devcontainer.json` and `.env` into project.

    Copies `devcontainer.json` for the specified dev container, updates its `image` field with the target tag, 
    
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
- `ai/cleanup/skills` - remove `.agents/skills` directory from project.

## Development

### Dev container images

#### Base

#### Final

### Skills

### Add suits

### Add and sync external
