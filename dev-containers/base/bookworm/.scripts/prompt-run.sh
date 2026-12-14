#!/usr/bin/env bash

set -Eeuo pipefail

function exit_with_err() {
    echo -e "\033[0;31m${1:-UnknownErr}\033[0m"
    exit 1
}

declare -a args=()

while [[ $# -gt 0 ]]; do
    args+=("$1")
    shift
done

prompt_file=".prompt-input.md"

if [ -s "$prompt_file" ]; then
    prompt=""
    if ! prompt="$(cat "$prompt_file")"; then
        exit_with_err "Cannot read prompt from '$prompt_file'"
    fi
    args+=("$prompt")
fi

cline "${args[@]}"
exit $?
