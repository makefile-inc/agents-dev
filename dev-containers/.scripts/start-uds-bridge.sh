#!/usr/bin/env bash

set -Eeuo pipefail

function start_uds_bridge() {
    local sock_path="$1"
    local listen_port="$2"
    local log_file="$3"

    if [ -S "${sock_path}" ] && ! pgrep -f "TCP-LISTEN:${listen_port}" >/dev/null 2>&1; then
        setsid -f socat -d -d \
            "TCP-LISTEN:${listen_port},bind=127.0.0.1,fork,reuseaddr" \
            "UNIX-CONNECT:${sock_path}" \
            </dev/null >"${log_file}" 2>&1
        sleep 1
        local msg="Unix socket '$sock_path' bridge was started on port '$listen_port'. Logs in '$log_file'"
        echo -e "\033[0;32m${msg}\033[0m"
    fi
}
