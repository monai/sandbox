ARG UV_VERSION=0.14.0

FROM ghcr.io/astral-sh/uv:${UV_VERSION} AS uv

FROM debian:trixie-slim AS base

ARG DEBIAN_FRONTEND=noninteractive
ARG AGENT_UID=1000
ARG AGENT_GID=1000

RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/*

COPY rootfs/usr/share/keyrings/docker.asc \
    rootfs/usr/share/keyrings/rex-archive-keyring.gpg \
    /usr/share/keyrings/
COPY rootfs/etc/apt/sources.list.d/docker.sources \
    rootfs/etc/apt/sources.list.d/rex.sources \
    /etc/apt/sources.list.d/
COPY rootfs/etc/apt/preferences.d/rex /etc/apt/preferences.d/

RUN apt-get update && apt-get install -y --no-install-recommends \
    docker-buildx-plugin \
    docker-ce \
    docker-ce-cli \
    docker-compose-plugin \
    iproute2 \
    openssh-client \
    openssh-server \
    procps \
    rex \
    sudo \
    tmux \
    && rm -rf /var/lib/apt/lists/* \
    && rm -f /etc/ssh/ssh_host_*_key /etc/ssh/ssh_host_*_key.pub

RUN groupadd --gid "$AGENT_GID" agent \
    && useradd --uid "$AGENT_UID" --gid "$AGENT_GID" --groups docker --create-home --shell /bin/bash agent \
    && install -d -o agent -g agent /home/agent/.local /home/agent/.local/bin \
    && mkdir -p /workspace \
    && chown agent:agent /workspace \
    && echo "agent ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/agent \
    && chmod 0440 /etc/sudoers.d/agent

COPY rootfs/etc/docker/ /etc/docker/
COPY rootfs/etc/profile.d/ /etc/profile.d/
COPY rootfs/etc/tmux.conf /etc/tmux.conf
COPY rootfs/usr/local/ /usr/local/

EXPOSE 22
USER agent
WORKDIR /workspace
ENTRYPOINT ["/usr/local/bin/sandbox-entrypoint"]
CMD ["sleep", "infinity"]

FROM base AS dev

USER root

ARG DEBIAN_FRONTEND=noninteractive

COPY rootfs/usr/share/keyrings/githubcli.asc \
    rootfs/usr/share/keyrings/nodesource.asc \
    /usr/share/keyrings/
COPY rootfs/etc/apt/sources.list.d/github-cli.sources \
    rootfs/etc/apt/sources.list.d/nodesource.sources \
    /etc/apt/sources.list.d/
COPY rootfs/etc/apt/preferences.d/nodejs /etc/apt/preferences.d/

RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    fd-find \
    gh \
    git \
    jq \
    less \
    locales \
    nodejs \
    python-is-python3 \
    python3 \
    ripgrep \
    unzip \
    xz-utils \
    && rm -rf /var/lib/apt/lists/* \
    && sed -i 's/^# *en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen \
    && locale-gen en_US.UTF-8

COPY --from=uv /uv /uvx /usr/local/bin/

ENV LANG=en_US.UTF-8

FROM dev AS slim-root

ARG DEBIAN_FRONTEND=noninteractive
ARG CLAUDE_CODE_VERSION=2.1.355
ARG CODEX_VERSION=0.179.0
ARG PI_CODING_AGENT_VERSION=1.11.0

RUN apt-get update && apt-get install -y --no-install-recommends \
    apparmor \
    bash-completion \
    bind9-dnsutils \
    file \
    iputils-ping \
    lsof \
    make \
    netcat-openbsd \
    patch \
    rsync \
    shellcheck \
    shfmt \
    socat \
    strace \
    time \
    vim \
    xxd \
    zip \
    && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /opt/npm && chown agent:agent /opt/npm

ENV NPM_CONFIG_PREFIX=/opt/npm

RUN runuser -u agent -- npm install -g \
    "@anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}" \
    "@earendil-works/pi-coding-agent@${PI_CODING_AGENT_VERSION}" \
    "@openai/codex@${CODEX_VERSION}" \
    && runuser -u agent -- npm cache clean --force

ENV PATH="${NPM_CONFIG_PREFIX}/bin:/home/agent/.local/bin:$PATH" \
    TERM=xterm-256color \
    COLORTERM=truecolor \
    LESS=-R \
    DISABLE_AUTOUPDATER=1

FROM slim-root AS full-root

ARG DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    chromium \
    pkg-config \
    && rm -rf /var/lib/apt/lists/*

RUN sed -i 's/^CHROMIUM_FLAGS=""/CHROMIUM_FLAGS="--no-sandbox"/' /usr/bin/chromium

ENV PUPPETEER_EXECUTABLE_PATH=/usr/bin/chromium

FROM slim-root AS slim
USER agent

FROM full-root AS full
USER agent
