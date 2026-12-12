# Muse4AI in a container (experimental, like the Linux build itself).
#
# Stage 1 builds the official Linux package from source, exactly like a
# release build: npm ci + npm run package:linux. Stage 2 is a minimal
# Ubuntu 24.04 runtime (the distro the Linux build is tested on) with a
# virtual screen for sign-in.
#
# Data (signed-in sessions, employees, vault) lives in the
# /home/muse4ai/.config/MuseStudio volume — treat that volume as a
# credential. See docker/README.md.

FROM node:24-bookworm AS build
WORKDIR /src
COPY desktop/package.json desktop/package-lock.json ./desktop/
RUN cd desktop && npm ci --no-audit --no-fund
COPY desktop ./desktop
# The desktop build imports the shared guide/skill content from the
# repository root (`@content` alias -> ../content, which in turn reads
# the Agent Skill files from ../agent-kit).
COPY content ./content
COPY agent-kit ./agent-kit
RUN cd desktop && npm run package:linux \
    && mkdir -p /opt/muse4ai \
    && tar -xzf release/Muse4AI-*-linux-x64.tar.gz -C /opt/muse4ai --strip-components=1 \
    && test -x /opt/muse4ai/muse4ai \
    && test -x /opt/muse4ai/muse4ai-app

FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive \
    HOME=/home/muse4ai \
    DISPLAY=:99 \
    TZ=America/Sao_Paulo

# Chromium/Electron libraries named in the Linux install guide (GTK 3, NSS,
# ALSA, libgbm, libxss) plus the usual Electron set, a virtual screen and
# VNC for the one-time sign-in.
RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl tzdata \
      xvfb x11vnc fluxbox dbus-x11 fonts-liberation \
      libgtk-3-0 libnss3 libasound2t64 libgbm1 libxss1 \
      libatk1.0-0 libatk-bridge2.0-0 libatspi2.0-0 libcups2 libdrm2 \
      libxkbcommon0 libxcomposite1 libxdamage1 libxfixes3 libxrandr2 \
      libpango-1.0-0 libcairo2 \
    && rm -rf /var/lib/apt/lists/*

COPY --from=build /opt/muse4ai /opt/muse4ai
COPY docker/entrypoint.sh /usr/local/bin/entrypoint.sh

# Non-root user. The Chromium sandbox helper is made setuid-root (the same
# fix install.sh --sandbox applies on a desktop) so the sandbox can work
# even where user namespaces are restricted, as in most containers. If it
# still refuses on your host, set MUSE4AI_NO_SANDBOX=1 (see README).
RUN useradd --create-home --uid 10001 --shell /bin/bash muse4ai \
    && mkdir -p /home/muse4ai/.config/MuseStudio /home/muse4ai/Pictures/Muse4AI \
    && chown -R muse4ai:muse4ai /home/muse4ai \
    && chown root:root /opt/muse4ai/chrome-sandbox \
    && chmod 4755 /opt/muse4ai/chrome-sandbox \
    && chmod +x /usr/local/bin/entrypoint.sh

USER muse4ai
WORKDIR /home/muse4ai

# 47821: agent API (MCP/REST). 5900: VNC to the virtual screen (sign-in only).
EXPOSE 47821 5900

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
