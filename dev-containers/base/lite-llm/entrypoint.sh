#!/usr/bin/env bash
set -Eeuo pipefail

SOCK_PATH="${LITELLM_UDS_PATH:-/sock/lite-llm.sock}"
CONFIG_PATH="${LITELLM_CONFIG_PATH:-/config/config.yaml}"

mkdir -p "$(dirname "${SOCK_PATH}")"
rm -f "${SOCK_PATH}"

if [ ! -f "${CONFIG_PATH}" ]; then
    echo "LiteLLM config file not found at '${CONFIG_PATH}'" >&2
    exit 1
fi

export CONFIG_FILE_PATH="${CONFIG_PATH}"
umask 0000
exec uvicorn litellm.proxy.proxy_server:app --uds "${SOCK_PATH}"
