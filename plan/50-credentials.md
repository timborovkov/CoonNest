# Credentials Registry

**Last updated:** 2026-04-18

This file documents **where credentials live** and **what credentials exist**.
It does NOT contain actual secrets. All actual values are in Vaultwarden.

## The three-layer secret storage

| Layer | Form | Contents |
|---|---|---|
| **Vaultwarden (primary)** | Live vault at `vault.<your-domain>`, synced to all clients | Every secret. Working copy. |
| **Encrypted USB in backpack** | VeraCrypt volume containing KeePassXC `.kdbx` | Quarterly cold backup. Includes age private key + Vaultwarden emergency kit. |
| **Sealed paper envelope at home** | Printed letter | Master passwords for Vaultwarden + VeraCrypt, age private key fragments, printed recovery codes for major 2FA accounts. |

Quarterly rebuild cadence for layers 2 and 3. See [`60-runbooks/bitwarden-cold-backup.md`](./60-runbooks/bitwarden-cold-backup.md) and [`60-runbooks/recovery-usb-rebuild.md`](./60-runbooks/recovery-usb-rebuild.md).

## Secrets inventory

Every item below has a Vaultwarden entry with the indicated name.
Rotation cadence noted where relevant.

### Account credentials

| Purpose | Vaultwarden entry | 2FA | Rotate |
|---|---|---|---|
| Personal email | `email-personal` | TOTP + YubiKey | yearly |
| Cloudflare account | `cloudflare-account` | TOTP + YubiKey | yearly |
| Namecheap (domains) | `namecheap` | TOTP + YubiKey | yearly |
| Tailscale | `tailscale` | TOTP + YubiKey | yearly |
| GitHub | `github` | TOTP + YubiKey | yearly |
| Backblaze | `backblaze` | TOTP | yearly |
| Resend | `resend` | TOTP | yearly |
| OpenAI | `openai` | TOTP | yearly |
| ISP self-service | `isp` | whatever the ISP supports (often SMS 2FA only) | — |
| Vaultwarden admin | `vaultwarden-admin-token` | — | yearly |
| Coolify admin | `coolify-admin` | TOTP | yearly |

### API keys / tokens

| Purpose | Vaultwarden entry | Rotate |
|---|---|---|
| Cloudflare API token (DNS edit scope) | `cf-api-token` | yearly |
| Cloudflare Access service token — Ollama API | `cf-access-ollama-api` | yearly |
| Backblaze B2 application key | `b2-application-key` | yearly |
| Resend API key | `resend-api-key` | yearly |
| OpenAI API key | `openai-api-key` | quarterly |
| Telegram bot token (for OpenClaw) | `telegram-bot-token` | quarterly |
| OpenClaw gateway token | `openclaw-gateway-token` | monthly |
| Forgejo access tokens (per use) | `forgejo-token-<purpose>` | per-use |
| GitHub PAT (for OpenClaw) | `github-pat-openclaw` | quarterly |
| ntfy topic (functions as a shared secret) | `ntfy-topic` | on leak |

### Passphrases / encryption keys

| Purpose | Vaultwarden entry | Also on paper? |
|---|---|---|
| Vaultwarden master password | — | **Yes (paper only, memorized)** |
| VeraCrypt volume passphrase (backpack USB) | `veracrypt-backpack-usb` | Yes |
| KeePassXC `.kdbx` master password | `keepassxc-backpack-kdbx` | Yes |
| `age` private key | `age-private-key` | Yes (envelope) |
| `restic` repository passphrase | `restic-passphrase` | Yes (envelope) |
| LUKS passphrase — raccoonnest-main data drive | `luks-main-data` | Yes |
| LUKS passphrase — raccoonnest-main backup drive | `luks-main-backup` | Yes |
| LUKS passphrase — raccoonnest-ai-1 data drive | `luks-ai-1-data` | Yes |
| LUKS passphrase — vault SSD | `luks-vault-ssd` | Yes |
| BIOS password — raccoonnest-main | `bios-main` | Yes |
| BIOS password — raccoonnest-ai-1 | `bios-ai-1` | Yes |

### SSH keys

| Key | Location | Authorized on |
|---|---|---|
| Laptop `tim@laptop` | `~/.ssh/id_ed25519` | raccoonnest-main, raccoonnest-ai-1, Forgejo |
| iPad key (if used) | per-device | as needed |
| `root@raccoonnest-main` | `/root/.ssh/id_ed25519` | raccoonnest-ai-1 (for rsync) |
| Coolify-managed key | Coolify-internal | raccoonnest-ai-1 |

### 2FA backups

- Aegis (Android) or Raivo (iOS) encrypted backup: on backpack USB VeraCrypt volume, refreshed quarterly
- Printed backup codes for GitHub, Cloudflare, Tailscale, Bitwarden, Backblaze, etc.: sealed envelope at home

### Guest access (rolling, review monthly)

| Guest | Service | Granted | Expires | Purpose |
|---|---|---|---|---|
| _(example — none currently)_ | | | | |

## Succession

- **Successor name:** _(fill in)_
- **Successor contact:** _(phone, email)_
- **Briefed on:** _(date)_
- **Envelope location:** _(described in sealed envelope instructions)_

See [`60-runbooks/succession.md`](./60-runbooks/succession.md).

## Last audits

| Date | Auditor | Scope | Result |
|---|---|---|---|
| 2026-XX-XX | Tim | Full registry review | _(log here)_ |

## Related runbooks

- [`60-runbooks/vaultwarden-setup.md`](./60-runbooks/vaultwarden-setup.md)
- [`60-runbooks/bitwarden-migration.md`](./60-runbooks/bitwarden-migration.md)
- [`60-runbooks/bitwarden-cold-backup.md`](./60-runbooks/bitwarden-cold-backup.md)
- [`60-runbooks/succession.md`](./60-runbooks/succession.md)
