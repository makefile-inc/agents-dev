ARG BASE_IMAGE

FROM ${BASE_IMAGE}

ARG USERNAME=vscode
ARG USER_UID=1000
ARG USER_GID=$USER_UID
ARG NODE_VERSION=26

ENV USERNAME="${USERNAME}" \
    USER_UID="${USER_UID}" \
    USER_GID="${USER_GID}" \
    NODE_VERSION="${NODE_VERSION}"

COPY ./VERSION /VERSION
COPY ./.scripts/apt-install.sh /apt-install.sh

RUN chmod 700 /apt-install.sh && \
    /apt-install.sh \
        ca-certificates \
        curl \
        git \
        sudo \
        openssh-client \
        ripgrep \
        fd-find \
        tree \
        socat \
        yq \
        jq \
    && rm -f /apt-install.sh

COPY ./.scripts/pre-start.sh /pre-start.sh
COPY ./.scripts/init-base.sh /init-base.sh
COPY ./.scripts/start-uds-bridge.sh /start-uds-bridge.sh
COPY ./.scripts/start-lite-llm-bridge.sh /start-lite-llm-bridge.sh
COPY ./.scripts/prompt-run.sh /usr/local/bin/prompt-run

RUN --mount=type=cache,target=/root/.npm chmod 700 /init-base.sh && \
    /init-base.sh && \
    rm -f /init-base.sh && \
    chmod 555 /usr/local/bin/prompt-run && \
    chmod 555 /start-uds-bridge.sh && \
    chmod 555 /start-lite-llm-bridge.sh
