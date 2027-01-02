ARG BASE_IMAGE

FROM ${BASE_IMAGE}

SHELL ["/bin/bash", "-Eeuo", "pipefail", "-c"]

ARG GO_VERSION
ARG GOLANGCI_LINT_VERSION
ARG GOPLS_VERSION
ARG DLV_VERSION

ENV GOPATH="/home/${USERNAME}/go" \
    GOROOT="/usr/local/go" \
    PATH="/usr/local/go/bin:/home/${USERNAME}/go/bin:${PATH}" \
    GOTOOLCHAIN="local"

COPY ./VERSION /VERSION
COPY ./.scripts/apt-install.sh /apt-install.sh

RUN chmod 700 /apt-install.sh && \
    /apt-install.sh \
        build-essential \
        pkg-config \
        make \
        shellcheck \
    && rm -f /apt-install.sh

# Install Go toolchain
RUN if [ -z "${GO_VERSION:-}" ]; then \
        echo "GO_VERSION build-arg is required" >&2; \
        exit 1; \
    fi; \
    arch="$(dpkg --print-architecture)"; \
    case "${arch}" in \
        amd64|arm64) ;; \
        *) echo "Unsupported architecture: ${arch}" >&2; exit 1 ;; \
    esac; \
    url="https://go.dev/dl/go${GO_VERSION}.linux-${arch}.tar.gz"; \
    rm -rf /usr/local/go; \
    curl -sSfL "${url}" | tar -xz -C /usr/local; \
    /usr/local/go/bin/go version

# Install golangci-lint directly from release tarball (avoiding broken install.sh)
RUN if [ -z "${GOLANGCI_LINT_VERSION:-}" ]; then \
        echo "GOLANGCI_LINT_VERSION build-arg is required" >&2; \
        exit 1; \
    fi; \
    arch="$(dpkg --print-architecture)"; \
    case "${arch}" in \
        amd64|arm64) ;; \
        *) echo "Unsupported architecture: ${arch}" >&2; exit 1 ;; \
    esac; \
    tmp_dir="/tmp/.go-lint-tmp"; \
    rm -rf "${tmp_dir}" && mkdir -p "${tmp_dir}"; \
    url="https://github.com/golangci/golangci-lint/releases/download/v${GOLANGCI_LINT_VERSION}/golangci-lint-${GOLANGCI_LINT_VERSION}-linux-${arch}.tar.gz"; \
    file_in_arch="golangci-lint-${GOLANGCI_LINT_VERSION}-linux-${arch}/golangci-lint"; \
    curl -sSfL "${url}" | tar -xz -C "${tmp_dir}" "${file_in_arch}"; \
    mv "${tmp_dir}/${file_in_arch}" /usr/local/bin/golangci-lint; \
    chmod 755 /usr/local/bin/golangci-lint; \
    rm -rf "${tmp_dir}"; \
    golangci-lint --version

# Install essential Go developer & agent tools globally into /usr/local/bin
RUN --mount=type=cache,target=/root/.cache/go-build \
    --mount=type=cache,target=/root/go/pkg/mod \
    GOBIN=/usr/local/bin go install "golang.org/x/tools/gopls@${GOPLS_VERSION:-latest}"; \
    GOBIN=/usr/local/bin go install "github.com/go-delve/delve/cmd/dlv@${DLV_VERSION:-latest}"; \
    GOBIN=/usr/local/bin go install "golang.org/x/tools/cmd/goimports@latest"; \
    mkdir -p "${GOPATH}/bin" "${GOPATH}/pkg" "${GOPATH}/src"; \
    chown -R "${USER_UID}:${USER_GID}" "${GOPATH}"

RUN mkdir -p \
        "${GOPATH}/bin" \
        "${GOPATH}/pkg/mod" \
        "${GOPATH}/src" \
        "/home/${USERNAME}/.cache/go-build" \
        "/home/${USERNAME}/.cache/golangci-lint" \
        "/home/${USERNAME}/.config/go"; \
    touch \
        "${GOPATH}/pkg/mod/.keep" \
        "/home/${USERNAME}/.cache/go-build/.keep"; \
    chown -R "${USER_UID}:${USER_GID}" \
        "${GOPATH}" \
        "/home/${USERNAME}/.cache" \
        "/home/${USERNAME}/.config"

COPY ./start-go-mod-proxy-bridge.sh /start-go-mod-proxy-bridge.sh
RUN chmod 555 /start-go-mod-proxy-bridge.sh

USER $USERNAME
