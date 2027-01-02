#!/usr/bin/env bash

set -Eeuo pipefail

if [ -z "${USERNAME:-}" ]; then
    echo "USERNAME not passed as env" >&2
    exit 1
fi

if [ -z "${USER_UID:-}" ]; then
    echo "USER_UID not passed as env" >&2
    exit 1
fi

if [ -z "${USER_GID:-}" ]; then
    echo "USER_GID not passed as env" >&2
    exit 1
fi

if [ -z "${NODE_VERSION:-}" ]; then
    echo "NODE_VERSION not passed as env" >&2
    exit 1
fi

# ensure group and user exist (safe if already present in base image)
if ! getent group "$USER_GID" >/dev/null 2>&1; then
    groupadd --gid "$USER_GID" "$USERNAME"
fi

if ! id -u "$USERNAME" >/dev/null 2>&1; then
    useradd --uid "$USER_UID" --gid "$USER_GID" -m "$USERNAME"
fi

# prepare dirs
mkdir -p "/home/$USERNAME/.vscode-server/bin" \
         "/home/$USERNAME/.vscode-server/data/Machine" \
         "/home/$USERNAME/.vscode-server/data/User/globalStorage/saoudrizwan.claude-dev" \
         "/home/$USERNAME/.cache" \
         "/home/$USERNAME/.config"
touch "/home/$USERNAME/.vscode-server/data/User/globalStorage/saoudrizwan.claude-dev/.keep"
chown -R "$USER_UID:$USER_GID" "/home/$USERNAME"

# prepare sudo
echo 'Defaults env_keep += "*"' > /etc/sudoers.d/keep-env
chmod 0440 /etc/sudoers.d/keep-env

# install node.js globally via nvm
export NVM_DIR="/usr/local/nvm"
mkdir -p "$NVM_DIR"
curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/v0.41.0/install.sh | PROFILE=/dev/null bash

set +eu
# shellcheck disable=SC1091
source "$NVM_DIR/nvm.sh"
nvm install "$NODE_VERSION"
nvm alias default "$NODE_VERSION"
nvm use default
set -eu

# install cline
npm install -g cline

# expose node, npm, npx, and cline globally without requiring nvm.sh sourcing
NODE_BIN_DIR="$(dirname "$(command -v node)")"
ln -sf "$NODE_BIN_DIR/node" /usr/local/bin/node
ln -sf "$NODE_BIN_DIR/npm" /usr/local/bin/npm
ln -sf "$NODE_BIN_DIR/npx" /usr/local/bin/npx
ln -sf "$NODE_BIN_DIR/cline" /usr/local/bin/cline

# expose nvm for interactive shells
cat <<'EOF' > /etc/profile.d/nvm.sh
export NVM_DIR="/usr/local/nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
EOF
chmod 0644 /etc/profile.d/nvm.sh

# Add git aliases
cat <<'EOF' > /etc/profile.d/099-git-aliases.sh
alias h='history | grep -i'
alias main-upg-git='git checkout main && git pull'
alias only-new-branch-git='git checkout -b'
alias new-branch-git='main-upg-git && only-new-branch-git'
alias nb='new-branch-git'
EOF
chmod 0644 /etc/profile.d/099-git-aliases.sh

# Add load /etc/profile.d/*.sh in /etc/bash.bashrc
# Dev containers run in not bash login shell
if ! grep -Fq '/etc/profile.d/*.sh' /etc/bash.bashrc 2>/dev/null; then
  cat <<'EOF' >> /etc/bash.bashrc

if [ -z "${_PROFILE_D_LOADED:-}" ] && [ -d /etc/profile.d ]; then
  _PROFILE_D_LOADED=1
  for f in /etc/profile.d/*.sh; do
    if [ -r "$f" ]; then
      . "$f"
    fi
  done
  unset f
fi
EOF
fi

# prepare bins and scripts
chmod 0555 /pre-start.sh
if command -v fdfind >/dev/null 2>&1 && ! command -v fd >/dev/null 2>&1; then
    ln -sf "$(command -v fdfind)" /usr/local/bin/fd
fi
