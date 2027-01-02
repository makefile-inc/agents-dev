#!/usr/bin/env bash

set -Eeuo pipefail

if [ "$#" -eq 0 ]; then
    echo "No any passed packages to apt install" >&2
    exit 1
fi

export DEBIAN_FRONTEND=noninteractive

apt-get -o Acquire::Retries=3 update
apt-get -o Acquire::Retries=3 install -y --no-install-recommends "$@"
apt-get clean && rm -rf /var/lib/apt/lists/*
