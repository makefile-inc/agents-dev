FROM mcr.microsoft.com/devcontainers/base:bookworm

COPY ./VERSION /VERSION
COPY ./pre-start.sh /pre-start.sh

RUN curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.41.0/install.sh | bash && \
    \. "$HOME/.nvm/nvm.sh" && \
    nvm install 26 && \
    npm install -g cline && \
    chmod 555 /cline-auth.sh
