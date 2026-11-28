# Runbooks

Setup, maintenance and recovery procedures for Raccoon Nest.

Replace deployment placeholders with your own values. Find the DNS suffix on Tailscale’s DNS page.

## Setup & operations

| Runbook | When to use |
|---|---|
| [`full-setup-main.md`](./full-setup-main.md) | Bare metal → operational `raccoonnest-main` |
| [`full-setup-ai.md`](./full-setup-ai.md) | Bare metal → operational `raccoonnest-ai-1` (or any ai-N) |
| [`tailscale-setup.md`](tailscale-setup.md) | Enroll hosts and configure private access |
| [`cloudflare-setup.md`](./cloudflare-setup.md) | Public web, DNS and optional mail routing |
| [`coolify-setup.md`](./coolify-setup.md) | Private dashboard, backups and deployments |
| [`coolify-ingress.md`](coolify-ingress.md) | One-time private and public web routing |
| [`add-coolify-server.md`](./add-coolify-server.md) | Adding `raccoonnest-ai-1` (or future boxes) as Coolify-managed server |
| [`add-new-service.md`](./add-new-service.md) | Generic new-service deployment checklist |
| [`add-new-subdomain.md`](./add-new-subdomain.md) | Choose access in Coolify and deploy |
| [`upgrade-coolify.md`](./upgrade-coolify.md) | Coolify minor + major upgrades |
| [`doc-discipline.md`](./doc-discipline.md) | Rules for keeping docs current as system evolves |

## Backups & recovery

| Runbook | When to use |
|---|---|
| [`backups-setup.md`](./backups-setup.md) | Initial restic + B2 + retention configuration |
| [`backup-retention.md`](./backup-retention.md) | Verify retention is enforced; troubleshoot when storage misbehaves |
| [`restore-from-backup.md`](./restore-from-backup.md) | Recover a deleted file or service data |
| [`test-restore.md`](./test-restore.md) | Quarterly automated restore verification |
| [`box-down.md`](./box-down.md) | Triage when a box is unreachable |
| [`recovery-usb-build.md`](./recovery-usb-build.md) | Initial Recovery USB construction |
| [`recovery-usb-use.md`](./recovery-usb-use.md) | How to rehydrate a box from a Recovery USB |
| [`recovery-usb-rebuild.md`](./recovery-usb-rebuild.md) | Quarterly USB refresh |
| [`replace-raccoonnest-main.md`](./replace-raccoonnest-main.md) | Total `raccoonnest-main` loss |
| [`replace-raccoonnest-ai.md`](./replace-raccoonnest-ai.md) | Total `raccoonnest-ai-1` loss |
| [`swap-gpu.md`](./swap-gpu.md) | GPU upgrade or replacement |
| [`succession.md`](./succession.md) | Preparing and maintaining offline recovery instructions |

## Services

| Runbook | When to use |
|---|---|
| [`vaultwarden-setup.md`](./vaultwarden-setup.md) | Deploy self-hosted Vaultwarden |
| [`bitwarden-migration.md`](./bitwarden-migration.md) | Optional: bulk-migrate Chrome/Keychain passwords |
| [`bitwarden-cold-backup.md`](./bitwarden-cold-backup.md) | Quarterly encrypted vault export to backpack USB |
| [`paperless-setup.md`](./paperless-setup.md) | Deploy Paperless-ngx as the receipt bucket |
| [`calcom-setup.md`](./calcom-setup.md) | Deploy Cal.com booking |
| [`forgejo-setup.md`](./forgejo-setup.md) | Self-hosted Git + container registry |
| [`deploy-personal-site.md`](./deploy-personal-site.md) | Next.js → `<primary-domain>` via GHCR |
| [`ai-services-setup.md`](./ai-services-setup.md) | Open WebUI, LibreChat, ComfyUI, Whisper, Kokoro, Jupyter on raccoonnest-ai-1 |
| [`opencode-setup.md`](./opencode-setup.md) | Laptop OpenCode → remote Ollama |
| [`openclaw-setup.md`](./openclaw-setup.md) | Sandboxed personal AI agent on Telegram |
| [`minecraft-toggle.md`](./minecraft-toggle.md) | Toggleable Minecraft server with Crafty |
| [`monitoring-setup.md`](./monitoring-setup.md) | Beszel + Uptime Kuma + Dozzle + Scrutiny + Trivy + Lynis |
| [`client-monitoring-setup.md`](./client-monitoring-setup.md) | Per-client monitoring + status pages |

## Security & encryption

| Runbook | When to use |
|---|---|
| [`crypto-wallet-safety.md`](./crypto-wallet-safety.md) | Trezor Safe 3 setup, Rotki integration, sending funds |
| [`file-encryption.md`](./file-encryption.md) | `age` for individual file encryption |
| [`cryptomator-setup.md`](./cryptomator-setup.md) | GUI vault for phone-syncable encrypted files |
| [`mount-vault.md`](./mount-vault.md) | LUKS vault SSD procedures |
| [`secure-deletion.md`](./secure-deletion.md) | shred, crypto-shredding, SSD wear-leveling reality |
| [`ssh-key-management.md`](./ssh-key-management.md) | Per-device SSH key strategy |
| [`secret-rotation.md`](./secret-rotation.md) | Master rotation schedule and per-secret procedures |
| [`ups-smartplug-setup.md`](./ups-smartplug-setup.md) | UPS + Shelly Plug S + apcupsd integration |

## Migration & maintenance

| Runbook | When to use |
|---|---|
| [`data-migration.md`](./data-migration.md) | Master index of migrations from existing services |
| [`google-photos-migration.md`](./google-photos-migration.md) | Google Photos → Immich with metadata preserved |
| [`ongoing-maintenance.md`](./ongoing-maintenance.md) | What you do quarterly + yearly + ad-hoc to keep things healthy |
| [`on-demand-services.md`](./on-demand-services.md) | Manage which services are always-on vs stop-when-idle |

## Cross-references

- Master plan: [`../00-architecture.md`](../00-architecture.md)
- Service registry: [`../30-services/`](../30-services/)
- Guest access patterns: [`../35-guest-access/`](../35-guest-access/)
- Network reference: [`../40-network.md`](../40-network.md)
- Credentials registry: [`../50-credentials.md`](../50-credentials.md)
- Architecture decisions: [`../70-decisions/`](../70-decisions/)
- Postmortem template: [`../80-postmortems/TEMPLATE.md`](../80-postmortems/TEMPLATE.md)
- Example configurations and scripts: [`../../examples/`](../../examples/) — scripts, compose templates, config file, status-page app (read that folder's README before using anything)
