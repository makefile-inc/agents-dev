---
name: makefile-defines
description: Write, refactor, and audit Bash function defines (`define INCLUDE_...`) inside GNU Makefile repositories of the `makefile-inc` organization.
---

# Writing and Auditing `makefile-inc` Bash Defines

You are developing reusable GNU Makefile snippets containing inline Bash (>= 4.2) functions for the `makefile-inc` organization.

## Core Architecture Rules

1. **Naming Conventions:**
   - Public macro name: `INCLUDE_<MODULE_NAME>` (e.g., `INCLUDE_YAML_UTILS`, `INCLUDE_DOCKER_UTILS`).
   - Public Bash functions: `snake_case` (e.g., `yaml_extract_key_val`, `docker_build`).
   - Private/internal helper functions: `__snake_case` with double underscore prefix (e.g., `__yq_run_content`, `__consume_docker_file`).
   - Local variables inside functions: `local var_name="..."`. For `nameref` variables (`local -n`), always prefix the local reference name with `__` (e.g., `local -n __dest_dict="$$1"`) to prevent circular reference collisions with caller variable names.

2. **Composition & Dependencies:**
   - Include dependent defines at the top of the `define` block using `${INCLUDE_...} \`.
   - Always rely on `INCLUDE_ECHO` (`echo_info`, `echo_warn`, `echo_err`, `exit_with_err`) and `INCLUDE_BASH` (`is_function_declared`, `is_array_var`, `is_dict_var`) rather than reimplementing checks.
   - All diagnostic logs MUST go to `stderr` (`echo_err`, `echo_warn`, `echo_info`). `stdout` is strictly reserved for functional return values.

3. **Subshell & `nameref` Safety:**
   - Never modify `nameref` variables (`local -n`) or global arrays/dicts inside a subshell `$(...)` or process substitution `<(...)` — changes will be lost in the parent shell.
   - If a function both mutates a `nameref` variable and produces a string result, accept a destination variable name via an environment variable (e.g., `RES_TAG_DEST_VAR`) or second `nameref` argument, or capture `stdout` via a unique file in `/dev/shm` (`mktemp -p /dev/shm`).

## Mandatory Syntax & Escaping Checklist (CRITICAL)

Because GNU Make collapses lines ending with `\` into a single shell line and expands single `$` before invoking `/usr/bin/env bash`, you MUST audit every line against these rules before outputting code:

1. **Make vs. Bash Variable Escaping:**
   - Make variables/macros MUST use single `$`: `$(CURDIR)`, `$(YQ_BIN_FULL)`, `${INCLUDE_ECHO}`.
   - ALL Bash variables, positional parameters, array expansions, command substitutions, and arithmetic MUST use double `$$`: `$$1`, `$$@`, `$$?`, `$$var`, `$${var:-}`, `$${arr[@]}`, `$$(cmd)`.
   - *Common bug to catch:* Single `$var` or `$(cmd)` intended for Bash.

2. **Single-Line Collapsing Safety:**
   - Every line inside `define ... endef` (except the very last line before `endef` if standalone, though keeping `; \` on all functions is standard for composability) MUST end with `; \` (or `\` after opening `{`, `(`, `then`, `else`, `do`).
   - **NO trailing whitespace after `\`!** A space after `\` breaks line continuation in Make.
   - Every `if [...]` or `if [[ ... ]]` MUST have `; then \` on the same line or `then \` on the next line.
   - Every `fi`, `done`, `esac`, and `}` MUST end with `; \`.

3. **Quote & Bracket Balance:**
   - Verify that every double quote `"` and single quote `'` is closed on the same logical statement before `; \`.
   - Use `printf '%s\n' "$$var"` instead of `echo "$$var"` when piping arbitrary content (e.g., YAML/JSON) to avoid flag injection (`-n`, `-e`).

4. **Portability (Linux & macOS):**
   - Remember macOS ships with BSD tools; use `$(AWK_BIN)`, `$(FIND_BIN)`, `$(TAR_BIN)` instead of raw `awk`, `find`, `tar` when writing cross-platform defines.
   - Use `[[ ... ]]` for Bash string/regex tests and `[ ... ]` for file/empty checks.

## Return Code Standards
- Return `0` on success.
- Return `255` (or `1`/`2` where documented) on invalid arguments, missing dependencies, or internal validation errors.
- Propagate underlying tool exit codes (`local ret=0; cmd || ret=$$?; return "$$ret"`) when wrapping external CLIs (`docker`, `yq`, `git`).

## Self-Verification Step (Mandatory)

After creating or editing any `.mk` file, you MUST run the validation script before finishing your response:
```bash
bash .agents/skills/makefile.inc/makefile-defines/scripts/validate_mk.sh <modified_file.mk>
```
If the script reports any errors or unescaped `$` warnings, fix them and re-run until it exits with `0`.
