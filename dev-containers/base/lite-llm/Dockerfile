ARG BASE_IMAGE

FROM ${BASE_IMAGE}

ARG LITELLM_VERSION

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PATH="/opt/litellm-venv/bin:${PATH}"

COPY ./VERSION /VERSION
COPY ./.scripts/apt-install.sh /apt-install.sh

RUN chmod 700 /apt-install.sh && \
    /apt-install.sh \
        ca-certificates \
        curl \
    && rm -f /apt-install.sh

RUN if [ -z "${LITELLM_VERSION:-}" ]; then \
        echo "LITELLM_VERSION build-arg is required" >&2; \
        exit 1; \
    fi && \
    python3 -m venv /opt/litellm-venv && \
    /opt/litellm-venv/bin/pip install --upgrade pip && \
    /opt/litellm-venv/bin/pip install "litellm[proxy]==${LITELLM_VERSION}"

COPY ./entrypoint.sh /usr/local/bin/litellm-uds-entrypoint
RUN chmod 555 /usr/local/bin/litellm-uds-entrypoint

ENTRYPOINT ["/usr/local/bin/litellm-uds-entrypoint"]
