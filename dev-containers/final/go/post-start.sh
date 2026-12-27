#!/usr/bin/env bash
set -Eeuo pipefail

SOCK_PATH="/run/goproxy/proxy.sock"
LISTEN_PORT="18877"
LOG_FILE="/tmp/goproxy-socat.log"

if [ -S "${SOCK_PATH}" ] && ! pgrep -f "TCP-LISTEN:${LISTEN_PORT}" >/dev/null 2>&1; then
    setsid -f socat -d -d \
        "TCP-LISTEN:${LISTEN_PORT},bind=127.0.0.1,fork,reuseaddr" \
        "UNIX-CONNECT:${SOCK_PATH}" \
        </dev/null >"${LOG_FILE}" 2>&1
    sleep 1
fi
