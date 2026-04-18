# Runbook: Upgrade Coolify

**Last updated:** 2026-04-18
**When:** Auto-updates are on at 04:00 daily; manually for major versions

## Preparation (always before any major upgrade)

### 1. Full backup first

```bash
# Trigger restic backup
sudo /root/scripts/backup.sh

# Trigger Coolify's own S3 backup
# In Coolify UI: Settings → Backups → Run Now
```

Confirm both succeed.

### 2. Read release notes

Coolify's GitHub releases page: `github.com/coollabsio/coolify/releases`.

Look for:
- Breaking changes
- Database migration steps
- Required manual action items
- Minimum system requirements (disk, RAM)

If this is a minor bump (4.x.Y → 4.x.Z): usually safe, auto-update handles.
If this is a major bump (4.x → 5.x): read carefully, take full backup, test on a side VM if possible.

### 3. Check state before

```bash
# What's running?
docker ps | grep coolify

# What version am I on?
curl -s http://localhost:8000/api/v1/version  # if API supports it
# OR
docker inspect coolify | grep -i image
```

Note the current version.

## Minor auto-update (4.x.Y → 4.x.Z)

These happen automatically at 04:00. Nothing to do except verify.

### Next morning check:
```bash
# Coolify UI → Dashboard. Should load.
# Check all services running: docker ps
# Check one representative app: visit its public URL
```

If issues: restore Coolify from its own S3 backup (Coolify UI → Settings → Backups → Restore).

## Major upgrade (4.x → 5.x)

Manual intervention recommended.

### 1. Disable auto-update temporarily

Coolify Settings → Update → Auto-update: OFF. So you control timing.

### 2. Full backup (see Preparation)

### 3. Check release notes for breaking changes

Specifically:
- Database schema migrations (Coolify will attempt automatically)
- Deprecated env vars
- Removed features you might use
- Changes to Docker compose behavior

### 4. Run the upgrade

Via Coolify UI: Settings → Update → Check for updates → Install.

OR via command line (as Coolify documents):
```bash
curl -fsSL https://cdn.coollabs.io/coolify/upgrade.sh | sudo bash
```

Coolify:
- Stops its own containers
- Pulls new image
- Runs DB migrations
- Restarts

Takes 5-15 minutes. Your apps DO keep running during — Coolify stopping doesn't stop the apps Coolify manages (Docker keeps them running).

### 5. Verify after

```bash
docker ps | grep coolify
# Coolify containers should all be up
```

In Coolify UI:
- Dashboard loads
- Servers list shows raccoonnest-main + raccoonnest-ai-1 (if added)
- All projects and apps visible
- Recent deployments still listed

Visit 3-5 apps' public URLs, verify they respond.

### 6. Test a new deployment

Redeploy any app to confirm the build/deploy pipeline still works:
- Coolify UI → any app → Redeploy
- Watch logs, verify container comes back up

### 7. Re-enable auto-update (for future minors)

Settings → Update → Auto-update: ON, maintenance window 04:00.

### 8. Postmortem / CHANGELOG

```
## 2026-XX-XX — Coolify upgraded 4.Y → 5.X
- Upgrade performed manually
- Release notes: <url>
- Breaking changes handled: <list>
- Downtime: ~8 min for Coolify UI, 0 for apps
- Verification: all services green
```

## Rollback

If upgrade breaks things:

1. **From Coolify's own S3 backup:** Settings → Backups → Restore → pick pre-upgrade backup
2. **From full system restore (last resort):**
   - Restore `/mnt/data/coolify/` from restic
   - `sudo docker rm -f $(docker ps -aq | grep coolify)`
   - Re-run Coolify install with pinned version: `curl -fsSL https://cdn.coollabs.io/coolify/install.sh | sudo bash -s -- --version <old-version>`

## Related

- [`backups-setup.md`](./backups-setup.md)
- [`coolify-setup.md`](./coolify-setup.md)
