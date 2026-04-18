# Runbook: Add a New Service (Coolify Pattern)

**Last updated:** 2026-04-18

## The checklist

A new service is deployed when you've done ALL of these. Skip any and you'll regret it later.

### Pre-deploy

- [ ] Chosen **which box** to deploy to
- [ ] Picked a **port** from the range in [`../30-services/ports.md`](../30-services/ports.md), updated that file in a commit
- [ ] Decided **access** — Tailnet-only / CF Access / Public / bearer-token
- [ ] Chosen a **subdomain** if exposing publicly
- [ ] Checked the **image** for CVEs: `trivy image <image-name>`
- [ ] Read the service's security best practices (env vars, default creds, etc.)

### Deploy

- [ ] Coolify → Create → picked source (template / Git / Docker image)
- [ ] Configured env vars (secrets entered in Coolify's env panel, not hardcoded)
- [ ] Mapped ports per port registry
- [ ] Mounted persistent volumes at `/mnt/data/<service>/`
- [ ] Deployed

### Expose

- [ ] Added Cloudflare Tunnel public hostname (if public or CF Access)
  - Per [`cloudflare-setup.md`](./cloudflare-setup.md)
- [ ] Added Cloudflare Access policy (if auth-protected)
- [ ] Tested access flow end-to-end

### Document

- [ ] Created `plan/30-services/<service>.md` with the standard template
- [ ] Updated `plan/30-services/ports.md` with the new entry
- [ ] Updated `plan/00-architecture.md` subdomain table
- [ ] Secret entries added to `plan/50-credentials.md` (names only, values in Vaultwarden)
- [ ] If it uses backups: confirmed the service's `/mnt/data/<service>/` path is covered in `backups-setup.md`

### Monitor

- [ ] Added Uptime Kuma monitor
- [ ] Notifications tested (ntfy fires)

### Backup

- [ ] First `backup.sh` run included the new service's data path
- [ ] Verified snapshot appears in `restic snapshots`
- [ ] Rotation policy appropriate (which retention tag: `app-data`, `financial`, etc.)

### Commit

- [ ] All docs committed
- [ ] CHANGELOG entry for today
- [ ] Pushed to GitHub

## Template for `plan/30-services/<service>.md`

```markdown
# <service>

**Deployed:** 2026-XX-XX
**Box:** raccoonnest-main
**Port:** 4020 (host) → 8080 (container)
**Subdomain:** example.<primary-domain>
**Access:** Cloudflare Access (<your-inbox>)

## What it does

One paragraph — what problem this service solves for you.

## Data location

`/mnt/data/<service>/` — includes Postgres DB if self-contained

## Backup tag

`app-data` (7d/4w/6m)

## Secrets

- `EXAMPLE_ADMIN_PASSWORD` — Vaultwarden entry "example-admin"
- `EXAMPLE_API_KEY` — Vaultwarden

## How to restart

```
# In Coolify UI: Service → Restart
# Or:
docker restart <container-name>
```

## Known issues

(Updated as you encounter them.)

## Related runbooks

- [deploy runbook if custom](../60-runbooks/...)
- [monitoring specifics if any](../60-runbooks/monitoring-setup.md)
```

## Examples you've used

- [`vaultwarden-setup.md`](./vaultwarden-setup.md)
- [`paperless-setup.md`](./paperless-setup.md)
- [`calcom-setup.md`](./calcom-setup.md)
- [`forgejo-setup.md`](./forgejo-setup.md)

Each follows the same pattern. For optional services (from the Optional Services list in the main plan), follow this runbook.

## Related

- [`add-new-subdomain.md`](./add-new-subdomain.md)
- [`doc-discipline.md`](./doc-discipline.md)
- [`cloudflare-setup.md`](./cloudflare-setup.md)
