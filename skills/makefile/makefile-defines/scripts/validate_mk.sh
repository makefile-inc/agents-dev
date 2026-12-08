#!/usr/bin/env bash

set -Eeuo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

function log_err() { echo -e "${RED}[ERROR]${NC} $*" >&2; }
function log_warn() { echo -e "${YELLOW}[WARN]${NC} $*" >&2; }
function log_info() { echo -e "${GREEN}[OK]${NC} $*" >&2; }

if [ "$#" -eq 0 ]; then
    log_err "Usage: $0 <file1.mk> [file2.mk ...]"
    exit 2
fi

HAS_SHELLCHECK="false"
if command -v shellcheck >/dev/null 2>&1; then
    HAS_SHELLCHECK="true"
else
    log_warn "shellcheck not found, running bash -n syntax check only"
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

EXIT_CODE=0

function check_file() {
    local mk_file="$1"
    if [ ! -f "$mk_file" ]; then
        log_err "File not found: $mk_file"
        EXIT_CODE=1
        return
    fi

    echo "=== Checking: $mk_file ==="

    # 1. spaces after '\' in the end of line
    local trailing_ws_lines=""
    if trailing_ws_lines="$(grep -nE '\\[[:space:]]+$' "$mk_file" || true)" && [ -n "$trailing_ws_lines" ]; then
        log_err "Found trailing whitespace after '\\' in $mk_file (breaks Make line continuation):"
        echo "$trailing_ws_lines" >&2
        EXIT_CODE=1
    fi

    # 2. per line scanning define INCLUDE_* ... endef
    local in_define="false"
    local define_name=""
    local define_start_line=0
    local line_num=0
    local raw_block=""

    while IFS= read -r line || [ -n "$line" ]; do
        line_num=$((line_num + 1))

        if [[ "$line" =~ ^define[[:space:]]+(INCLUDE_[A-Za-z0-9_]+) ]]; then
            in_define="true"
            define_name="${BASH_REMATCH[1]}"
            define_start_line="$line_num"
            raw_block=""
            continue
        fi

        if [[ "$in_define" == "true" ]]; then
            if [[ "$line" =~ ^endef[[:space:]]*$ ]]; then
                validate_define_block "$mk_file" "$define_name" "$define_start_line" "$raw_block"
                in_define="false"
                define_name=""
                raw_block=""
            else
                raw_block+="${line}"$'\n'
            fi
        fi
    done < "$mk_file"

    if [[ "$in_define" == "true" ]]; then
        log_err "Unclosed 'define $define_name' starting at line $define_start_line in $mk_file"
        EXIT_CODE=1
    fi
}

function validate_define_block() {
    local mk_file="$1"
    local define_name="$2"
    local start_line="$3"
    local block="$4"

    # find not-escaping Bash-variables ($var или ${var} без $$)
    # ignore known prefixes Make: $(...), ${INCLUDE_...}, ${CURDIR}, ${MAKE}, ${*_BIN*}, ${*_PATH*}
    local suspicious_vars=""
    suspicious_vars="$(printf '%s' "$block" | grep -nE '(^|[^$])\$([a-z_][a-zA-Z0-9_]*|[0-9@#?*!])' || true)"
    if [ -n "$suspicious_vars" ]; then
        log_warn "Possible unescaped single '\$' in $define_name ($mk_file:$start_line):"
        echo "$suspicious_vars" >&2
    fi

    # emulation expand GNU Make -> Bash
    # 1. replace Make-calls $(...) и ${INCLUDE_...} for safe stub __MAKE_VAR__
    # 2. replace $$ на $
    # 3. remove '\' at end of line (join as Make)
    local expanded_sh="$TMP_DIR/${define_name}.sh"

    printf '%s' "$block" | awk '
    {
        # replace $$ on temp mark
        gsub(/\$\$/, "__DOLLAR_ESCAPED__")
        # replace single Make-vars $(VAR) и ${VAR} on stub
        gsub(/\$\([A-Za-z0-9_.-]+\)/, "__MAKE_VAR__")
        gsub(/\$\{[A-Za-z0-9_.-]+\}/, "__MAKE_VAR__")
        # return $ for Bash
        gsub(/__DOLLAR_ESCAPED__/, "$")

        # if line end on \, delete \ and print without new line (as Make)
        if ($0 ~ /\\$/) {
            sub(/\\$/, "")
            printf "%s", $0
        } else {
            print $0
        }
    }
    END { print "" }
    ' > "$expanded_sh"

    # add header for bash / shellcheck
    local check_script="$TMP_DIR/${define_name}_wrapped.sh"
    {
        echo "#!/usr/bin/env bash"
        cat "$expanded_sh"
    } > "$check_script"

    # bash -n (syntax, quotes, parentheses, if/then/fi)
    local bash_err=""
    if ! bash_err="$(bash -n "$check_script" 2>&1)"; then
        log_err "Bash syntax error in $define_name ($mk_file:$start_line):"
        echo "$bash_err" >&2
        EXIT_CODE=1
        return
    fi

    # "run shellcheck" (if installed)
    # exclude SC2154 (external variables/functions from another INCLUDE_*), SC1090, SC2034
    if [[ "$HAS_SHELLCHECK" == "true" ]]; then
        local sc_out=""
        if ! sc_out="$(shellcheck -s bash -e SC2154,SC2034,SC2120,SC2119 "$check_script" 2>&1)"; then
            log_warn "ShellCheck findings in $define_name ($mk_file:$start_line):"
            echo "$sc_out" >&2
        fi
    fi

    log_info "$define_name passed syntax validation"
}

for f in "$@"; do
    check_file "$f"
done

exit "$EXIT_CODE"
