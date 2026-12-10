ARG BASE_IMAGE

FROM ${BASE_IMAGE}

COPY ./VERSION /VERSION
COPY ./.scripts/apt-install.sh /apt-install.sh

RUN chmod 700 /apt-install.sh && \
    /apt-install.sh \
        shellcheck \
        shfmt \
        bats \
        make \
    && rm -f /apt-install.sh

USER $USERNAME
