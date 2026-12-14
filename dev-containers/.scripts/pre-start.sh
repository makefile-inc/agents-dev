#!/usr/bin/env bash

set -Eeuo pipefail

function exit_with_err() {
    echo -e "\033[0;31m${1:-UnknownErr}\033[0m"
    exit 1
}

function echo_warn() {
    echo -e "\033[0;33m${1:-}\033[0m"
}

function echo_info() {
    echo -e "\033[0;32m${1:-}\033[0m"
}

# remove quotes in env values. docker env parser got error when pass quoted string
for var in CLINE_PROVIDER CLINE_API_KEY CLINE_BASE_URL CLINE_MODEL; do
  val="${!var:-}"
  val="${val%\"}"
  val="${val#\"}"
  val="${val%\'}"
  val="${val#\'}"
  printf -v "$var" '%s' "$val"
done

if [ -z "${CLINE_PROVIDER:-}" ]; then
    exit_with_err "CLINE_PROVIDER env not passed!"
fi

if [ -z "${CLINE_MODEL:-}" ]; then
    exit_with_err "CLINE_MODEL env not passed!"
fi

declare -a args=(
    "-p"
    "$CLINE_PROVIDER"
    "-m"
    "$CLINE_MODEL"
)

if [ -n "${CLINE_API_KEY:-}" ]; then
    args+=("-k")
    args+=("$CLINE_API_KEY")
fi

if [ -n "${CLINE_BASE_URL:-}" ]; then
    args+=("-b")
    args+=("$CLINE_BASE_URL")
fi

if ! cline auth "${args[@]}"; then
    exit_with_err "Cline auth FAILED!"
fi

function link_skills() {
    local pwd_dir=""
    if ! pwd_dir="$(pwd)"; then
        echo_warn "Cannot get pwd dir for link skills. Skip"
        return 0
    fi

    local skills_dir="${pwd_dir}/.agents/skills"
    if [ ! -d "$skills_dir" ]; then
        echo_warn "Skills dir '$skills_dir' is not found or not dir for link skills. Skip"
        return 0
    fi

    local -a links=(
        "${HOME}/.gemini/skills"
        "${HOME}/.claude/skills"
    )

    for l in "${links[@]}"; do
        local additional_dir=""
        if ! additional_dir="$(dirname "$l")"; then
            echo_warn "Cannot extract dir to create from '$l' for link skills. Skip"
            continue
        fi

        if ! mkdir -p "$additional_dir"; then
            echo_warn "Cannot create dir '$additional_dir' for link skills. Skip"
            continue
        fi

        if ! ln -sfn "$skills_dir" "$l"; then
            echo_warn "Cannot create symlink from '$skills_dir' to '$l' for link skills. Skip"
            continue
        fi
    done
}


link_skills || true

echo_info "Dev container prepared and started!"
echo_info "Cline authorized with provider ${CLINE_PROVIDER}/${CLINE_MODEL}"
echo_info "You can use cline cli directly or via 'prompt-run' command"
echo_info "All arguments passed to prompt-run passed to cline"
echo_info "and if .prompt-input.md file not empty"
echo_info "pass prompt from .prompt-input.md as last cline arg"

exit 0
