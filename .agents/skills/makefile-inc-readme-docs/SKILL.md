---
name: makefile-inc-readme-docs
description: Synchronize `README.md` documentation with `.mk` files in `makefile-inc` repositories.
---

# Updating `README.md` in `makefile-inc`

Whenever a variable, `define INCLUDE_*`, or target is added or modified in `.mk` files, update the corresponding section in `README.md` using the exact Markdown structure of the repository.

## Section Placement Rules

1. **`### Variables`** (under `## Pre-definitions`):
   - Format: `- <VAR_NAME> - <description>. By default <default>. Can be redeclared with <OVERRIDE_VAR>.`

2. **`#### Utils bash-functions includes`** (under `### Definitions`):
   - Document every public `INCLUDE_*` block and its public functions.
   - Maintain a working `Example:` block at the end of the define section showing `include *.mk` and a target calling the functions with proper `$$` escaping.

### Exact Markdown Template for `INCLUDE_*`:
```markdown
- `INCLUDE_<NAME>` - add next sh functions:
  - `<func_name>` - <short summary>.

    <Detailed description of stdout/stderr behavior and exit codes.>

    **WARNING!** <Any critical warning, e.g., subshell/nameref caveats.>

    Arguments:
    - `$1` - <argument description>.

      Can be passed via env `<ENV_NAME>`

      Required.
    - `$2` - <argument description>.

      Optional. By default `<default>`

    Also, can be passed next envs:
    - `<ENV_NAME>=<val>` - <description>

    Example:
    ```Makefile
    include *.mk

    _test/<example>:
    	@${INCLUDE_<NAME>} \
    	...
    ```
```

3. **`## Targets`** (under the relevant `### <Category>` subheading):
   - Document every target that has a `##` help comment.
   - List all `@##~` parameters under `Params:`.

### Exact Markdown Template for Targets:
```markdown
- `<target/name>` - <target description>.
  **WARNING! <Any critical warning, e.g., recursive \$(MAKE) requirement!>**

  Params:
  - `<PARAM_NAME>` = *<PLACEHOLDER>* - <description>. Required.
  - `<OPT_PARAM>` = *<PLACEHOLDER>* - <description>. Optional. By default `<default>`

    Example:
    ```Makefile
    <example/usage>: export <PARAM_NAME> = <value>
    <example/usage>: ## <description>
    	@$(MAKE) <target/name>
    ```
```
