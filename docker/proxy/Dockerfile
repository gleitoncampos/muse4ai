# Minimal HTTP proxy sidecar so an account has a working proxy with no
# external provider: egress is the Docker host's own connection.
# It is reachable only inside the compose network (no published port) and
# only accepts clients from private address ranges.
# Whether Muse4AI accepts a local proxy like this is part of the experiment;
# if you already have a proxy you are allowed to use, prefer that one and
# delete this service.
FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update \
    && apt-get install -y --no-install-recommends tinyproxy ca-certificates curl \
    && rm -rf /var/lib/apt/lists/*
COPY tinyproxy.conf /etc/tinyproxy/tinyproxy.conf
USER nobody
EXPOSE 8888
ENTRYPOINT ["tinyproxy", "-d", "-c", "/etc/tinyproxy/tinyproxy.conf"]
