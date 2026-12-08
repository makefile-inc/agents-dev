# agents-dev

Dev images and agents skills initializations for your repositories


## defines

- `INCLUDE_AGENTS` - add next sh functions:
  - `ai_settings_extract_suit_name` - extract base suit name from AI settings YAML file.

    Validates the YAML settings file and extracts the `suit` key value. Prints the trimmed suit name to `stdout` (empty string if `suit` is `null` or empty). Writes diagnostic messages to `stderr`. Returns `0` on success, `1` on validation or extraction error.

    Arguments:
    - `$1` - path to AI settings YAML file.

      Required.

  - `ai_validate_base_skill_name` - validate base skill suit name.

    Checks that the base skill suit name is non-empty, contains no `/`, and is not listed in `__AI_FORBIDDEN_BASE_SUITS` (e.g., `external`). Writes errors to `stderr`. Returns `0` on success, `1` on validation error.

    Arguments:
    - `$1` - base skill suit name.

      Required.

  - `ai_validate_custom_skill_path` - validate custom skill relative path.

    Checks that the custom skill path is non-empty, relative (no leading `/`), and does not contain `..` traversal segments. Writes errors to `stderr`. Returns `0` on success, `1` on validation error.

    Arguments:
    - `$1` - relative path to custom skill or skill suit.

      Required.

  - `ai_sync_dev_container` - sync `devcontainer.json` and `.env` into project.

    Copies `devcontainer.json` for the specified dev container into `.devcontainer/`, sets the `image` key to the target tag from `tags.yaml`, and creates `.devcontainer/.env` from `example.env` if it does not exist yet. Skips gracefully if dev container name is empty or `null`. Writes logs to `stderr`. Returns `0` on success, `1` on error.

    Arguments:
    - `$1` - dev container name.

      Required.
    - `$2` - base suit name (used in warning messages).

      Optional.

  - `ai_sync_skills` - sync AI skills from source suits/paths into destination directory.

    Resolves skill directories (including single skills with `SKILL.md` and symlinked skills within the source root) and copies them into the destination folder. Deletes obsolete managed skills that are no longer configured, while keeping unmanaged local skills untouched. Writes logs to `stderr`. Returns `0` on success, `1` on error.

    **WARNING!** The first argument is passed by `nameref` (`local -n`) — pass the array variable name without `$`, and avoid variable name collisions with internal `__` variables.

    Arguments:
    - `$1` - name of the Bash array variable containing skill suit names or relative paths.

      Required.
    - `$2` - path to source skills root directory.

      Required.
    - `$3` - path to destination skills directory.

      Required.

    Example:
    ```Makefile
    include ai.mk

    _test/sync-agents:
    	@\${INCLUDE_AGENTS} \
    	declare -a skills=("go" "external/anthropic/pdf"); \
    	if ! ai_sync_skills "skills" "./skills" "./.agents/skills"; then \
    		exit_with_err "Failed to sync skills"; \
    	fi
    ```

### AI agents. Dev container

- `ai/sync/dev-container` - init/sync agents dev container in project.

  Params:
  - `$(CURDIR)/.ai-agents.yaml` - configuration file specifying `suit` and `custom_skills`. Required.

    Example:
    ```Makefile
    sync-dev: ## Sync project dev container
    	@\$(MAKE) ai/sync/dev-container
    ```

- `ai/cleanup/dev-container` - remove dev container settings from project.

    Example:
    ```Makefile
    clean-dev: ## Clean project dev container
    	@\$(MAKE) ai/cleanup/dev-container
    ```

### AI agents. Agents

- `ai/sync/skills` - init/sync agents skills in project.

  Params:
  - `$(CURDIR)/.ai-agents.yaml` - configuration file specifying `suit` and `custom_skills`. Required.

    Example:
    ```Makefile
    sync-skills: ## Sync project AI skills
    	@\$(MAKE) ai/sync/skills
    ```

- `ai/cleanup/skills` - remove only skills from project.

    Example:
    ```Makefile
    clean-skills: ## Clean project AI skills
    	@\$(MAKE) ai/cleanup/skills
    ```

- `ai/sync` - init/sync agents skills and dev container in project.

  Params:
  - `$(CURDIR)/.ai-agents.yaml` - configuration file specifying `suit` and `custom_skills`. Required.

    Example:
    ```Makefile
    init-agents: ## Sync dev container and AI skills
    	@\$(MAKE) ai/sync
    ```

