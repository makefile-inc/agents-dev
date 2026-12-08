ARG BASE_IMAGE

FROM ${BASE_IMAGE}

ARG USERNAME=vscode
ARG USER_UID=1000
ARG USER_GID=$USER_UID

RUN apt-get update && export DEBIAN_FRONTEND=noninteractive \
    && apt-get install -y --no-install-recommends \
       ca-certificates curl git sudo openssh-client \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

RUN apt-get update && export DEBIAN_FRONTEND=noninteractive \
    && apt-get install -y shellcheck shfmt bats make

RUN mkdir -p /home/$USERNAME/.vscode-server/bin \
    && chown -R $USER_UID:$USER_GID /home/$USERNAME

RUN echo 'Defaults env_keep += "*"' > /etc/sudoers.d/keep-env \
    && chmod 0440 /etc/sudoers.d/keep-env

RUN mkdir -p /home/$USERNAME/.vscode-server/data/Machine \
    && chown -R $USERNAME:$USERNAME /home/vscode

RUN mkdir -p /home/$USERNAME/.vscode-server/bin \
             /home/$USERNAME/.vscode-server/data/Machine \
             /home/$USERNAME/.vscode-server/data/User/globalStorage \
    && chown -R $USERNAME:$USERNAME /home/vscode

USER $USERNAME
