#!/usr/bin/env bash

set -Eeuo pipefail

# shellcheck disable=SC1091
if ! source "/start-uds-bridge.sh"; then
    err_msg="Cannot source /start-uds-bridge.sh"
    echo -e "\033[0;31m${err_msg}\033[0m"
    exit 1
fi

start_uds_bridge "/run/goproxy/proxy.sock" "18877" "/tmp/goproxy-socat.log"
exit $?
