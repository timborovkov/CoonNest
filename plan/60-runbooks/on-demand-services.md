# Runbook: On-Demand Services

**Last updated:** 2026-04-18

Some services don't need to run 24/7 — they hold no live state and you only use them occasionally. Stopping them when idle saves RAM (2-4 GB on AI box) and a small amount of electricity.

## Profiles

Defined in [`00-architecture.md` § On-demand vs always-on](../00-architecture.md#on-demand-vs-always-on-services).

Quick reference:

| Profile | Services | Default state |
|---|---|---|
| `always-on` | Immich, Syncthing, Vaultwarden, Paperless, Forgejo, Cal.com, Next.js site, Coolify, Homarr, monitoring stack, OpenClaw, status pages | Running |
| `on-demand-ai` | ComfyUI, Jupyter, LibreChat | **Stopped by default** — start when used |
| `on-demand-game` | Crafty + Minecraft server | Stopped by default |
| `on-demand-optional` | Anything from P4 deployed | Per-service decision |

## The simple `svc.sh` wrapper script

Lives at `/root/scripts/svc.sh`. Wraps `docker` to start/stop named services without remembering compose file paths.

```bash
sudo /root/scripts/svc.sh start comfyui
sudo /root/scripts/svc.sh stop comfyui
sudo /root/scripts/svc.sh status
sudo /root/scripts/svc.sh status comfyui
sudo /root/scripts/svc.sh start ai          # whole profile
sudo /root/scripts/svc.sh stop ai           # whole profile
```

The script reads service definitions from `/root/scripts/svc-config.yml`:

```yaml
profiles:
  ai:
    - comfyui
    - jupyter
  game:
    - crafty

services:
  comfyui:
    container: comfyui
  jupyter:
    container: jupyter
  crafty:
    container: crafty
  librechat:
    container: librechat
```

When you ask to start a profile, all listed containers in that profile are started. Same for stop.

## Coolify UI alternative

You can also stop/start from Coolify UI:
- Coolify dashboard → service → Stop / Start

This is fine for occasional use. The script is faster for "I need this for the next 30 min" workflows.

## Auto-stop when idle

`scripts/idle-reaper.sh` runs hourly via cron. Stops services that have been idle past their threshold:

```yaml
# /root/scripts/idle-config.yml

services:
  comfyui:
    idle_threshold_min: 30
    check: http
    url: http://localhost:8188/queue
    # if /queue shows no recent jobs for 30 min, stop
  jupyter:
    idle_threshold_min: 120
    check: http
    url: http://localhost:8888/api/sessions
    # if no active sessions for 2h, stop
  crafty:
    idle_threshold_min: 10
    check: http_with_auth
    url: http://localhost:8123/api/v2/servers/{server-id}/stats
    # if 0 players for 10 min, stop
```

Reaper runs:
```
0 * * * * /root/scripts/idle-reaper.sh
```

If a service was stopped and you try to access it via Cloudflare Tunnel, you get a 502 (because nothing is listening). You SSH in, run `svc.sh start <n>`, and access works in ~30 seconds.

This is the manual-wake pattern. True wake-on-access (502 → spin up → retry) needs a reverse proxy that intercepts. Doable but over-engineered for this scale.

## When to add a service to on-demand

Move a service to on-demand when:
1. It uses ≥1 GB RAM idle (not just slept)
2. You use it less than once a week
3. It holds no live state that must be available always (a stopped Vaultwarden is unacceptable; a stopped ComfyUI is fine)

Don't move to on-demand:
- Photos, files (always-on for phone backup)
- Vaultwarden (must be reachable)
- Public site, monitoring, status pages
- Anything with cron/background jobs (e.g., Paperless's auto-consume)

## The mobile shortcut for waking services

For services you start often, set up a Shortcuts (iOS) or Tasker (Android) shortcut:

- iOS Shortcut: SSH command → `sudo /root/scripts/svc.sh start comfyui`
- Bind to a Home Screen icon

Tap → wait 30s → service is up. Faster than opening Coolify UI.

## OpenClaw integration

OpenClaw can have a skill: `start-comfyui`, `stop-comfyui`, etc. Just calls the same `svc.sh` via the OpenClaw shell tool. Then "Hey RaccoonNest, fire up ComfyUI for me" via Telegram works.

Add the skill once you've vetted it (per [`openclaw-setup.md`](./openclaw-setup.md) skill-vetting process).

## Verification

- [ ] `svc.sh status` lists all configured services with current state
- [ ] `svc.sh start comfyui` brings ComfyUI online; `comfyui.<primary-domain>` responds within 30s
- [ ] `svc.sh stop comfyui` stops ComfyUI; container gone from `docker ps`
- [ ] `svc.sh start ai` starts the whole AI profile
- [ ] Reaper cron scheduled and idle-stopping ComfyUI after threshold

## Related

- [`add-new-service.md`](./add-new-service.md) — when deploying a new service, decide profile during deployment
- [`monitoring-setup.md`](./monitoring-setup.md) — Uptime Kuma should NOT alert on intentionally-stopped on-demand services (mark as "Maintenance" in Kuma when stopping for a while)
- Script sketch: [`../../examples/scripts/svc.sh`](../../examples/scripts/svc.sh)
