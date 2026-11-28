# Compose Templates

Docker Compose templates for the services in RaccoonNest's plan. Use these as a starting point — paste into Coolify's compose editor or run with `docker compose up -d` directly.

## Use a template

Select a Compose file and set its variables locally or in Coolify. Verify the persistent mount paths and keep the loopback port bindings. For a Coolify web app, [choose an app domain](../../plan/60-runbooks/add-new-subdomain.md) and target the container port. Remove the example host port mapping if the app needs only the Coolify proxy. For a standalone service, keep the loopback binding and use the matching [Tailscale listener](../../plan/60-runbooks/tailscale-setup.md).

Set `NEST_MAIN_FQDN` and `NEST_AI_FQDN` where used. The value is the host’s full MagicDNS name, without a scheme or port. Run `docker compose config --quiet` before deploying.

## Index

| Template | Service | Runs on |
|---|---|---|
| [`vaultwarden.yml`](./vaultwarden.yml) | Password manager | raccoonnest-main |
| [`paperless.yml`](./paperless.yml) | Document mgmt + OCR | raccoonnest-main |
| [`forgejo.yml`](./forgejo.yml) | Git + container registry | raccoonnest-main |
| [`calcom.yml`](./calcom.yml) | Calendar booking | raccoonnest-main |
| [`rotki.yml`](./rotki.yml) | Crypto tracking (read-only) | raccoonnest-main |
| [`openclaw.yml`](./openclaw.yml) | Personal AI agent (sandboxed) | raccoonnest-main |
| [`crafty.yml`](./crafty.yml) | Minecraft server manager | raccoonnest-main |
| [`monitoring-stack.yml`](./monitoring-stack.yml) | Uptime Kuma + Dozzle + Scrutiny | raccoonnest-main |
| [`homarr.yml`](./homarr.yml) | Dashboard (drag-and-drop, 40+ integrations) | raccoonnest-main |
| [`open-webui.yml`](./open-webui.yml) | Ollama chat UI (simple) | raccoonnest-ai-1 |
| [`librechat.yml`](./librechat.yml) | Ollama chat UI (power: tools, multi-provider) | raccoonnest-ai-1 |
| [`comfyui.yml`](./comfyui.yml) | Image generation | raccoonnest-ai-1 |
| [`whisper-kokoro.yml`](./whisper-kokoro.yml) | STT + TTS | raccoonnest-ai-1 |
| [`jupyter.yml`](./jupyter.yml) | Notebooks with GPU | raccoonnest-ai-1 |

## Not included (use Coolify's built-in templates)

Some services are better deployed through Coolify's one-click template because the template includes extra sidecar configuration and DB provisioning:

- **Immich** — photo/video. Use Coolify template; it handles the ML + Postgres + Redis sidecars.
- **Syncthing** — file sync. Use Coolify template.
- **Beszel** — metrics collector. Install via Beszel's own installer; agents installed on each host.
- **Coolify** — itself; installed via `curl | bash` per `coolify-setup.md`.

## Ollama

Ollama installs bare-metal on `raccoonnest-ai-1`, NOT as a container, per `full-setup-ai.md`. This lets it access GPU directly without NVIDIA Container Toolkit acrobatics. Only the *consumers* of Ollama (Open WebUI, ComfyUI, etc.) are containers.

## Secrets placeholders

Templates use `${VAR}` format. Set actual values via Coolify's env UI:

| Var | Purpose |
|---|---|
| `VAULTWARDEN_ADMIN_TOKEN` | Vaultwarden admin panel auth |
| `RESEND_API_KEY` | SMTP for all services |
| `PUSH_INSTALLATION_ID` / `PUSH_INSTALLATION_KEY` | Vaultwarden push notifications |
| `PAPERLESS_SECRET_KEY` / `PAPERLESS_ADMIN_PASSWORD` / `PAPERLESS_DB_PASSWORD` | Paperless |
| `CALCOM_NEXTAUTH_SECRET` / `CALCOM_ENCRYPTION_KEY` / `CALCOM_DB_PASSWORD` / `GOOGLE_API_CREDENTIALS` | Cal.com |
| `FORGEJO_DB_PASSWORD` | Forgejo Postgres |
| `OPENAI_API_KEY` / `TELEGRAM_BOT_TOKEN` / `OPENCLAW_GATEWAY_TOKEN` | OpenClaw |
| `JUPYTER_TOKEN` | Jupyter auth |
| `DOZZLE_PASSWORD_HASH` | Dozzle bcrypt password |
| `HOMARR_ENCRYPTION_KEY` | Homarr-stored credentials encryption |
| `LIBRECHAT_JWT_SECRET` / `LIBRECHAT_JWT_REFRESH_SECRET` / `LIBRECHAT_CREDS_KEY` / `LIBRECHAT_CREDS_IV` / `LIBRECHAT_MEILI_MASTER_KEY` | LibreChat secrets |

All these live in Vaultwarden as the primary source of truth. See [`plan/50-credentials.md`](../../plan/50-credentials.md).

## Updates

Select reviewed image versions for real deployments. Read the release notes and take a backup before changing an image. Verify service health after redeploying.

## Related

- [`plan/30-services/ports.md`](../../plan/30-services/ports.md) — port registry
- [`plan/60-runbooks/add-new-service.md`](../../plan/60-runbooks/add-new-service.md) — deployment checklist
