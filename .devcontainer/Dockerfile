ARG RUBY_VERSION=4.0.10
FROM ghcr.io/rails/devcontainer/images/ruby:${RUBY_VERSION}

USER root
# age encrypts the backups; shellcheck reads the scripts in bin/ci.
RUN apt-get update && apt-get install -y --no-install-recommends \
    neovim \
    ripgrep \
    fd-find \
    age \
    shellcheck \
    && rm -rf /var/lib/apt/lists/*
# Debian ships fd as fdfind; give it the name every doc and muscle memory uses.
RUN ln -sf "$(which fdfind)" /usr/local/bin/fd
USER vscode

ENV LANG=C.UTF-8
