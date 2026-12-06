---
name: makefile-code-docs
description: Generate inline code documentation for `INCLUDE_*` defines, Makefile targets (`##`), and target parameters (`@##~`) in `makefile-inc` repositories.
---

# Inline Code Documentation Standard (`makefile-inc`)

You must document all public defines, targets, and parameters directly in the `.mk` files using the exact syntax parsed by `out_help_for_file` and human maintainers.

## 1. Documenting `define INCLUDE_*`

Place the comment block immediately above `define INCLUDE_<NAME>`. Document ONLY public functions (skip `__private` helpers).

### Exact Template:
```makefile
# INCLUDE_<NAME> - add next sh functions:
#   <func_name> - <short single-line summary>
#     <Detailed behavior description, stdout/stderr contract, and return codes.>
#     WARNING! <Any critical caveat, e.g., nameref subshell restriction.>
#     Function returns 0 on success, 1 (or 255) on error.
#     Arguments:
#       \$1 - <arg description>
#            <Can be passed via env ENV_NAME>
#            Required. (or Optional. By default <default_val>)
#       \$2 - <arg description>
#            Optional.
#     Also, can be passed next envs:
#       ENV_VAR_NAME=value - <description>
define INCLUDE_<NAME>
...
endef
```

## 2. Documenting Targets and Parameters (`make help` integration)

`01-help.mk` parses `##@`, `##`, and `@##~` comments to render `make help`.

1. **Group Headers (`##@`):**
   Use `##@ <Group Name>` to group related targets (e.g., `##@ Docker`, `##@ Checks`).
2. **Target Description (`##`):**
   Add `## <description>` on the target definition line. Targets without `##` are hidden from `make help`.
3. **Target Parameters (`@##~`):**
   Add `@##~` lines at the very beginning of the target recipe (indented with a hard TAB `\t`).

### Exact Template:
```makefile
##@ <Category Name>

<target/name>: <prerequisites> ## <Concise target description>
	@##~ <PARAM_NAME>=<PLACEHOLDER> - <parameter description>
	@##~ <OPTIONAL_PARAM>=<PLACEHOLDER> - <description>. Optional. By default <default>
	@##~   <SUB_ITEM> - <nested detail if parameter supports placeholders/modes>
	@\${INCLUDE_ECHO} \
	...
```
