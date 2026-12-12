# Muse4AI in Docker (experimental)

Runs the experimental Linux build in a container, built from source the same
way the release archive is built. This is not a supported deployment yet:
signing in to the real Muse on Linux has not been tested by the maintainers,
so treat the first run as an experiment — ideally with a secondary Muse
account you can afford to lose.

## What you get

```text
Docker host
  ├─ muse4ai        Electron app on a virtual screen (Xvfb), non-root
  │                 API/MCP published only on ${BIND_IP}:47821
  │                 VNC published only on 127.0.0.1:5900 (sign-in)
  │                 volumes: muse4ai-data (sessions/employees/vault),
  │                          muse4ai-media (generated media)
  └─ muse4ai-proxy  tinyproxy sidecar, http://proxy:8888 inside the
                    compose network, no published port
```

Every Muse account needs a working proxy and there is no direct-connection
fallback. The sidecar gives you one with no external provider: egress is the
Docker host's own connection. Whether the app accepts a local proxy like
this is part of the experiment. If you already have a proxy you are allowed
to use, delete the `proxy` service and use yours. Never use a proxy to get
around region or usage restrictions: verification, limits and unsupported
regions pause the account, and that pause is the answer.

## First run

```bash
cd docker
cp .env.example .env   # BIND_IP (host Tailscale IP) + VNC_PASSWORD
docker compose build
docker compose up -d
docker compose logs -f
```

Sign in through the virtual screen, over an SSH tunnel:

```bash
ssh -L 5900:127.0.0.1:5900 <docker-host>
# VNC client -> localhost:5900, password from .env
```

In the app, in this order:

1. **Settings › Proxy** — add `http://proxy:8888` (or your own proxy) and
   run *Test all*. Fix a failing proxy before assigning it.
2. **Accounts › Add account** — alias, the tested proxy, then sign in to
   Muse yourself in its window. Connection mode *Auto*, concurrency 1
   while experimenting.
3. **Employee** — attach the account. If the account already has a profile
   (identity/memory/skills), adopt it as-is; never *Clean, then load* over a
   profile you care about. Export the employee ZIP backup.
4. **Sharing** — choose *Private network* so the published port reaches the
   API (it starts off/loopback). Generate a `generate` key for your agent;
   `staff` is "trust as yourself", never give it to an agent.
5. Remove `VNC_PASSWORD` from `.env` and
   `docker compose up -d --force-recreate`.

Check from another machine on the same private network:

```bash
curl http://<BIND_IP>:47821/v1/health
claude mcp add --transport http muse4ai http://<BIND_IP>:47821/mcp \
  --header "Authorization: Bearer msk_YOUR_KEY"
```

## Security notes

- The `muse4ai-data` volume holds signed-in sessions and, because there is
  no desktop keyring in a container, vault secrets unencrypted
  (`--password-store=basic`). Treat the volume as a credential: encrypted
  backups, never shared.
- The API port is published only on `BIND_IP`. Do not publish it on every
  interface, and do not put a public tunnel in front of a first experiment.
- Web pages run without Chromium's sandbox by default
  (`MUSE4AI_NO_SANDBOX=1`): the sandbox cannot create namespaces under
  `cap_drop: ALL` (the zygote dies with "Operation not permitted", seen
  in CI), so the hardened, non-root container is the boundary. The image
  still sets up the setuid `chrome-sandbox` helper; to use the sandbox
  instead, set `MUSE4AI_NO_SANDBOX=0` and add `cap_add: [SYS_ADMIN]` to
  the service — a broader container capability in exchange for the
  renderer sandbox. Pick deliberately.
- Automating a signed-in Muse session can conflict with Muse's terms; the
  app warns about this on first open. The account risk is yours.

## Updating

Rebuild from the new source and recreate; data stays in the volumes:

```bash
git pull
cd docker && docker compose build && docker compose up -d
```

Back up the volumes (or export the employee ZIP) before updating across
beta versions: schema migrations may not roll back.

## Removing everything

```bash
docker compose down -v   # deletes sessions, employees and media volumes
```

## CI

The `Docker` workflow (`.github/workflows/docker.yaml`) validates the
compose file, shellchecks the entrypoint, builds both images and
smoke-tests the stack: the proxy must proxy, the app must start on the
virtual screen and stay up, and VNC must answer. It never signs in to a
real Muse account.

## Troubleshooting, in likely order

- **Missing library** — the log names it; add the package to
  `docker/Dockerfile` and rebuild.
- **Sandbox refusal** — try `MUSE4AI_NO_SANDBOX=1` to confirm the cause,
  then decide whether that trade-off is acceptable on your host.
- **Proxy test fails / blank Muse window** — the proxy is the problem, not
  the container; the app never falls back to a direct connection.
- **API unreachable on the published port** — sharing mode is probably
  still off/loopback inside the app (step 4 above).
- **Account paused** (verification/limit/region) — stop; do not switch
  modes or proxies to get around it.
