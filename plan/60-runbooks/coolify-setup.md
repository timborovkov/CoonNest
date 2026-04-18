# Runbook: Coolify Post-Install Configuration

**Last updated:** 2026-04-18
**Time:** 45 min
**Prerequisites:** Coolify installed via `full-setup-main.md`, Cloudflare Tunnel up, Resend API key ready

## Step 1: First-run wizard

Access `http://raccoonnest-main:8000`. Create admin account with strong password → save to Vaultwarden.

## Step 2: Expose via Cloudflare Tunnel

Already added in `cloudflare-setup.md`: `coolify.<primary-domain>` → `localhost:8000` with CF Access policy.

In Coolify → Settings:
- **Instance URL:** `https://coolify.<primary-domain>`
- **API Token:** generate one, save to Vaultwarden (for bootstrap scripts and automation)

## Step 3: Configure backups to B2

Coolify has its own S3 backup layer, parallel to restic.

Settings → Backups → S3:
- **Endpoint:** `https://s3.eu-central-003.backblazeb2.com` (or your B2 region's endpoint)
- **Bucket:** `tim-raccoonnest-backup`
- **Path prefix:** `/coolify/`
- **Access Key ID:** your B2 key ID
- **Secret Access Key:** your B2 application key
- **Region:** `eu-central-003` (or yours)
- Test connection → should succeed
- Enable: **daily automatic backups**

Coolify will now dump its own internal Postgres + all managed databases to B2 nightly.

## Step 4: Notifications

Settings → Notifications:
- **Email (Resend):**
  - SMTP host: `smtp.resend.com`
  - Port: 587
  - Username: `resend`
  - Password: your Resend API key
  - From: `coolify@<primary-domain>`
  - To: `<your-inbox>`
  - Test → should arrive
- **Webhook (ntfy):**
  - URL: `https://ntfy.sh/<your-ntfy-topic>`
  - Headers: none
  - Test → phone buzzes

Subscribe Coolify to notify on: deployment failures, container crashes, backup failures.

## Step 5: Build resource caps

Settings → Advanced → Build:
- **Max CPU:** 2.0
- **Max Memory:** 2 GB
- **Build timeout:** 30 minutes
- **Build cache retention:** 7 days

This prevents builds from starving running services.

## Step 6: Deployments retention

Settings → Advanced → Deployments:
- **Retention:** 5 per application
- **Build cache:** clear weekly

## Step 7: Auto-update Coolify

Settings → Update:
- **Auto-update:** enabled
- **Maintenance window:** 04:00-05:00 Europe/<your-timezone>
- Coolify will patch itself during this window

## Step 8: Teams and permissions

For now: you are the only user. When you want to give a guest access later:
- Teams → Create team → add member by email → role: "Viewer" (read-only) or "Admin"
- Per-project sharing: not granular in current Coolify; use Tailscale shares for specific services instead

See [`plan/35-guest-access/README.md`](../35-guest-access/README.md).

## Step 9: Create first destination server

Even though you're deploying locally on `raccoonnest-main`, Coolify requires a "destination":

Servers → default "localhost" server should already exist. Verify it's green.

Later, add `raccoonnest-ai-1` via [`add-coolify-server.md`](./add-coolify-server.md).

## Step 10: Project structure

Think of Coolify projects as collections of related services. Suggested layout:

| Project | Purpose |
|---|---|
| `infrastructure` | Coolify itself, Homepage, monitoring, status pages |
| `personal-cloud` | Immich, Syncthing, Vaultwarden, Paperless |
| `web-presence` | Next.js site, Cal.com |
| `dev-infrastructure` | Forgejo |
| `ai-services` (P2) | Ollama, Open WebUI, ComfyUI, Whisper, TTS, Jupyter |
| `agent` (P2.5) | OpenClaw |
| `games` (P3) | Minecraft, Crafty |
| `optional` | Any optional services from the list |

Create projects now; apps go into them as you deploy.

## Step 11: Verify

- [ ] `https://coolify.<primary-domain>` loads behind CF Access
- [ ] API token works (curl test)
- [ ] B2 backup test successful
- [ ] Email + ntfy notifications both test-successfully
- [ ] Build resource caps applied
- [ ] Auto-update enabled

## Troubleshooting

**Can't access Coolify UI:** check `docker ps` for coolify containers. `sudo docker logs coolify`. If database is corrupt, Coolify has its own recovery from its S3 backups.

**S3 test fails:** verify B2 endpoint matches your bucket's region (S3-compatible URL format). Application key needs write permission to bucket.

**Resend test fails:** check API key is correct, domain is verified in Resend, port is 587 (not 465).

## Related

- [`cloudflare-setup.md`](./cloudflare-setup.md)
- [`backups-setup.md`](./backups-setup.md)
- [`add-coolify-server.md`](./add-coolify-server.md)
