# Canonical Port Registry

**Last updated:** 2026-04-18

Single source of truth for ports in use across RaccoonNest. Grep this file before picking a port for a new service.

## Port range allocation

| Range | Category |
|---|---|
| 22, 2222 | SSH (system + Forgejo) |
| 80, 443 | Reverse proxy / Cloudflare Tunnel edges (no direct container binds) |
| 3000-3099 | User-facing web apps (Next.js site, Cal.com, Homepage, Open WebUI, status pages) |
| 4000-4099 | Internal-facing web UIs (Paperless, Firefly III if used, Rotki) |
| 5000-5099 | Databases (Postgres — Coolify-managed, don't manually conflict) |
| 6000-6099 | Message queues, Redis |
| 7000-7099 | Forgejo web |
| 8000-8099 | Admin dashboards (Coolify, Syncthing, Vaultwarden, Beszel, Uptime Kuma, Dozzle, Scrutiny) |
| 8100-8199 | More admin/specialty (Vaultwarden, Crafty, etc.) |
| 8800-8899 | AI web UIs (Kokoro TTS, ComfyUI is at 8188 by convention) |
| 9000-9099 | Monitoring endpoints (Whisper API) |
| 11434 | Ollama (fixed by upstream) |
| 25565 | Minecraft (fixed by upstream) |

## Registered ports

### On `raccoonnest-main`

| Port | Service | Subdomain | Access | P-tier |
|---|---|---|---|---|
| 22 | system SSH | — | key auth, LAN + tailnet | P1 |
| 2222 | Forgejo SSH | `git.<primary-domain>:2222` | key auth | P1 |
| 2283 | Immich | `photos.raccoonnest-main.<tailnet>` | tailnet | P1 |
| 3000 | Homepage | `home.raccoonnest-main.<tailnet>` | tailnet | P1 |
| 3010 | Next.js personal site | `<primary-domain>` | public | P1 |
| 3020 | Cal.com | `calendar-booking.<primary-domain>` | public + Cal auth | P1 |
| 3030 | OpenClaw | `agent.<primary-domain>` | CF Access | P2.5 |
| 3050 | Status page | `raccoonnest-main.<primary-domain>` | public | P1 |
| 4010 | Paperless-ngx | `receipts.<primary-domain>` | CF Access | P1 |
| 4030 | Rotki | `rotki.raccoonnest-main.<tailnet>` | tailnet | P3 |
| 7000 | Forgejo web | `git.<primary-domain>` | CF Access | P1 |
| 8000 | Coolify | `coolify.<primary-domain>` | CF Access | P1 |
| 8090 | Beszel | `metrics.raccoonnest-main.<tailnet>` | tailnet | P1 |
| 8091 | Uptime Kuma | `uptime.raccoonnest-main.<tailnet>` | tailnet | P1 |
| 8092 | Dozzle | `logs.raccoonnest-main.<tailnet>` | tailnet | P1 |
| 8093 | Scrutiny | `disks.raccoonnest-main.<tailnet>` | tailnet | P1 |
| 8100 | Vaultwarden | `vault.<primary-domain>` | CF Access | P1 |
| 8123 | Crafty Controller | `mc-admin.<primary-domain>` | CF Access | P3 |
| 8384 | Syncthing UI | `files.raccoonnest-main.<tailnet>` | tailnet | P1 |
| 25565 | Minecraft | `mc.<primary-domain>` | TCP forward | P3 |

### On `raccoonnest-ai-1`

| Port | Service | Subdomain | Access | P-tier |
|---|---|---|---|---|
| 22 | system SSH | — | key auth, tailnet | P2 |
| 3001 | Open WebUI | `ollama-chat.<primary-domain>` | CF Access | P2 |
| 3050 | Status page | `raccoonnest-ai-1.<primary-domain>` | public | P2 |
| 8188 | ComfyUI | `comfyui.<primary-domain>` | CF Access | P2 |
| 8880 | Kokoro TTS | `tts.raccoonnest-ai-1.<tailnet>` | tailnet | P2 |
| 8888 | Jupyter | `jupyter.<primary-domain>` | CF Access + token | P2 |
| 9000 | Whisper | `whisper.raccoonnest-ai-1.<tailnet>` | tailnet | P2 |
| 11434 | Ollama | `ollama-api.<primary-domain>` | CF Access service token | P2 |

> **In my implementation.** `<primary-domain>` is `timb.dev`.

## Port conflicts to watch for

- **Syncthing default** is 8384 — conflicts if another service wants that
- **Gitea/Forgejo default** is 3000 — we've remapped to 7000 to free 3000 for Homepage / Next.js
- **Coolify ships on 8000** — this is canonical, don't move

## Before adding a new service

1. Grep this file for the port you want: `grep ":<port>" ports.md`
2. Pick a free port in the appropriate range
3. **Add the entry here first**, commit, THEN deploy
4. If the upstream image has a fixed internal port, map to an available host port

## Related

- [`add-new-service.md`](../60-runbooks/add-new-service.md) — full checklist for new deployments
- [`add-new-subdomain.md`](../60-runbooks/add-new-subdomain.md) — access pattern selection
