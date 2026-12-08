---
name: makefile-targets
description: Write Makefile targets, variables, and dependency chains following `makefile-inc` conventions.
---

# Writing `makefile-inc` Targets and Variables

You are writing GNU Makefile targets and variables for the `makefile-inc` ecosystem.

## Target Design Rules

1. **File Naming & Ordering:**
   - Numbered prefixes control load order: `00-common.mk`, `01-*.mk`, ..., `08-docker.mk`, and entrypoint `include.mk.inc`.
   - Repository root directory variable pattern: `_INC_MK_<REPO_NAME>_ROOT_DIR`.

2. **Variable Conventions:**
   - Internal/default paths and binary versions use `?=`:
     ```makefile
     YQ_VERSION ?= 4.45.1
     YQ_BIN_NAME ?= yq
     YQ_BIN_FULL ?= \((BINARIES_PATH)/\)(YQ_BIN_NAME)
     ```
   - User-overridable path overrides follow `SET_<NAME>_PATH` (e.g., `SET_BUILD_PATH`, `SET_BINARIES_PATH`).

3. **Recursive `$(MAKE)` Calls (CRITICAL):**
   - GNU Make caches target execution within a single `make` invocation.
   - If a target (`install/binary`, `check/installed/bin`, `common/license/check`, build targets with different `export` envs) is meant to be called multiple times with different parameters, you MUST invoke it via recursive `$(MAKE)`:
     ```makefile
     install/yq: export INSTALL_BIN_NAME = \$(YQ_BIN_NAME)
     install/yq: export INSTALL_BIN_VERSION = \$(YQ_VERSION)
     install/yq: ## Install yq binary
     	@\$(MAKE) install/binary # USE MAKE FOR PREVENT SKIP TARGET!
     ```

4. **Target Recipe Structure:**
   - Prefix recipes with `@` to keep terminal output clean.
   - Include required Bash defines at the top of the recipe:
     ```makefile
     my/target: ## Target description
     	@##~ PARAM_NAME=VAL - parameter description
     	@\${INCLUDE_ECHO} \
     	\({INCLUDE_YAML_UTILS} \ 	if [ -z "\)\${PARAM_NAME:-}" ]; then \
     		exit_with_err "PARAM_NAME is required"; \
     	fi; \
     	echo_info "Success"
     ```
   - Declare non-file targets under `.PHONY:`.
