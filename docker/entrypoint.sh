#!/bin/bash
# Virtual screen + optional VNC (sign-in), then the app.
# Flags after the launcher name pass through to the app unchanged.
set -euo pipefail

rm -f /tmp/.X99-lock
Xvfb :99 -screen 0 1600x1000x24 -nolisten tcp &
sleep 1
fluxbox >/dev/null 2>&1 &

# VNC only starts when VNC_PASSWORD is set. Publish the port on the host
# loopback only and reach it through an SSH tunnel; remove the password
# after sign-in and recreate the container.
if [ -n "${VNC_PASSWORD:-}" ]; then
  x11vnc -storepasswd "$VNC_PASSWORD" /tmp/vncpasswd >/dev/null
  x11vnc -display :99 -rfbauth /tmp/vncpasswd -forever -shared -bg -o /tmp/x11vnc.log
fi

args=(--password-store=basic)
# No desktop keyring in a container: --password-store=basic keeps vault
# secrets unencrypted in ~/.config/MuseStudio/vault.json (readable only by
# the container user). The data volume is a credential; back it up encrypted.

if [ "${MUSE4AI_NO_SANDBOX:-0}" = "1" ]; then
  args+=(--no-sandbox)
fi

exec /opt/muse4ai/muse4ai "${args[@]}" "$@"
