# Runbook: Restore from Backup

**Last updated:** 2026-04-18
**Applies to:** Restoring files or full datasets from restic backups (local or B2)
**Estimated time:** 5 min (single file) to 2-4 hours (full restore of large datasets)
**When to use:**
- Accidentally deleted a file and need it back
- A service's data got corrupted
- Testing backup integrity (quarterly)
- Full-box restore after replacement hardware (see `recovery-usb-use.md` for that — this is lower-level)

## Quick reference

```bash
# List all snapshots
sudo -E restic -r /mnt/backup/restic snapshots

# Restore a single file from most recent snapshot
sudo -E restic -r /mnt/backup/restic restore latest --target /tmp/restore --include /mnt/data/sync/some/file.txt

# Restore from specific snapshot (get ID from `snapshots` command)
sudo -E restic -r /mnt/backup/restic restore abc123def --target /tmp/restore

# Restore from B2 instead of local (identical syntax, different repo path)
sudo -E restic -r b2:tim-raccoonnest-backup:/restic snapshots
sudo -E restic -r b2:tim-raccoonnest-backup:/restic restore latest --target /tmp/restore --include /mnt/data/sync/some/file.txt
```

Environment variables come from `/root/.restic-env` — source it first or use `sudo -E`.

---

## Scenario 1: Restore a single file or folder

The most common case. You deleted something and want it back.

### Step 1: Identify the file path

Where was the file? Full absolute path.

Example: you deleted `/mnt/data/sync/docs/contract-acme.pdf` yesterday.

### Step 2: List snapshots to pick the right one

```bash
sudo -E restic -r /mnt/backup/restic snapshots
```

Output looks like:
```
ID        Time                 Host           Tags                   Paths
----------------------------------------------------------------------------
a1b2c3d4  2026-04-17 03:00:01  raccoonnest-main  files                  /mnt/data/sync
a1b2c3d5  2026-04-17 03:00:02  raccoonnest-main  immich                 /mnt/data/immich/library
a1b2c3d6  2026-04-17 03:00:03  raccoonnest-main  dbs                    /mnt/data/dbdumps
...
b2c3d4e5  2026-04-18 03:00:01  raccoonnest-main  files                  /mnt/data/sync
```

The `files` tag covers `/mnt/data/sync`. You want one from **before** the delete — say the 2026-04-17 snapshot. Note the ID (`a1b2c3d4`).

### Step 3: Restore to a temp location first

**Never restore directly over existing data** — you might overwrite something you still need. Restore to a temp dir, then copy what you want.

```bash
mkdir -p /tmp/restore-single

sudo -E restic -r /mnt/backup/restic restore a1b2c3d4 \
    --target /tmp/restore-single \
    --include /mnt/data/sync/docs/contract-acme.pdf
```

### Step 4: Verify and move

```bash
ls -la /tmp/restore-single/mnt/data/sync/docs/
# Should see contract-acme.pdf

# Move to target location
sudo cp /tmp/restore-single/mnt/data/sync/docs/contract-acme.pdf /mnt/data/sync/docs/
sudo chown $USER:$USER /mnt/data/sync/docs/contract-acme.pdf

# Clean up
sudo rm -rf /tmp/restore-single
```

Done. Syncthing will propagate back to your other devices automatically.

---

## Scenario 2: Restore entire service data (e.g., Paperless broke)

A service's data directory got corrupted or lost. Restore the whole directory.

### Step 1: Stop the service

Stop the Coolify app managing it so no writes happen during restore:
```bash
# In Coolify UI: Service → Stop
# Or via docker directly if needed:
docker stop paperless-app paperless-db paperless-redis
```

### Step 2: Back up the current (possibly broken) state, just in case

```bash
sudo mv /mnt/data/paperless /mnt/data/paperless.broken-$(date +%Y%m%d)
```

### Step 3: Restore

```bash
mkdir -p /tmp/restore-paperless

sudo -E restic -r /mnt/backup/restic restore latest \
    --target /tmp/restore-paperless \
    --include /mnt/data/paperless \
    --tag financial

# Move into place
sudo mv /tmp/restore-paperless/mnt/data/paperless /mnt/data/paperless
sudo chown -R 1000:1000 /mnt/data/paperless  # UID Paperless runs as; check your compose
```

### Step 4: Restore the database

Paperless has a Postgres DB managed by Coolify. The DB dump lives at `/mnt/data/dbdumps/paperless-YYYYMMDD.sql.gz`.

```bash
# Start just the DB container
docker start paperless-db

# Restore from latest dump
sudo gunzip -c /mnt/data/dbdumps/paperless-20260417.sql.gz | \
    docker exec -i paperless-db psql -U postgres
```

### Step 5: Start the service

```bash
# In Coolify UI: Service → Start
```

Verify Paperless UI loads, documents are present, search works.

Once verified, delete the broken backup:
```bash
sudo rm -rf /mnt/data/paperless.broken-20260418
```

---

## Scenario 3: Restore from B2 (local USB unavailable)

Same commands, different repo. Use when you're at fresh hardware without the local backup drive, or when local is corrupted.

```bash
# Source env vars
source /root/.restic-env

# Then all commands use the B2 repo
sudo -E restic -r b2:tim-raccoonnest-backup:/restic snapshots
sudo -E restic -r b2:tim-raccoonnest-backup:/restic restore latest --target /tmp/restore --include /mnt/data/sync/...
```

**B2 restore is slower** — proportional to your internet download speed. Expect 10-30 MB/s on a 1 Gbps fibre connection; a 100 GB restore takes 1-3 hours.

---

## Scenario 4: Full dataset restore after fresh hardware

Used during `recovery-usb-use.md` flow. This runbook focuses on the restic portion:

```bash
# Assuming fresh raccoonnest-main with Docker + restic installed,
# and /mnt/data mounted empty:

source /root/.restic-env

# List snapshots to confirm access
sudo -E restic -r b2:tim-raccoonnest-backup:/restic snapshots

# Restore everything
sudo -E restic -r b2:tim-raccoonnest-backup:/restic restore latest --target /

# This writes to /mnt/data/* per the original paths
```

For large restores, use `--verify` after to check integrity:
```bash
sudo -E restic -r b2:tim-raccoonnest-backup:/restic check --read-data-subset=5%
```

---

## Scenario 5: Quarterly restore test (recommended)

Do this every 3 months to verify backups are actually restorable. Calendar reminder.

```bash
# Pick a random file
FILE=/mnt/data/sync/$(ls /mnt/data/sync | shuf -n 1)

# Compute its current hash
ORIG_HASH=$(sha256sum "$FILE" | cut -d' ' -f1)

# Restore to tmp
mkdir -p /tmp/restore-test
sudo -E restic -r b2:tim-raccoonnest-backup:/restic restore latest \
    --target /tmp/restore-test \
    --include "$FILE"

# Compare
RESTORED_HASH=$(sha256sum /tmp/restore-test${FILE} | cut -d' ' -f1)

if [ "$ORIG_HASH" = "$RESTORED_HASH" ]; then
    echo "✓ Restore test passed"
else
    echo "✗ MISMATCH — investigate immediately"
fi

# Cleanup
sudo rm -rf /tmp/restore-test
```

Log result in `CHANGELOG.md`:
```
## 2026-07-01 — Quarterly restore test
- Test file: /mnt/data/sync/docs/some-file.pdf
- Source: B2
- Result: PASS (SHA256 match)
```

---

## Troubleshooting

**"wrong password"** when running restic: the `RESTIC_PASSWORD_FILE` env var isn't pointing to the right file, or the file contents don't match the repo's password. Check `/root/.restic-pass`.

**"unable to open repository"** with B2: B2 credentials expired or wrong. Verify `B2_ACCOUNT_ID` and `B2_ACCOUNT_KEY` in `/root/.restic-env`. Test with `rclone` or Backblaze's web UI.

**Restore is very slow from local:** backup drive might be disconnected or unhealthy. Check `dmesg | tail`. `sudo mount | grep /mnt/backup`.

**Restore from B2 is very slow:** check your upload/download bandwidth with `speedtest-cli`. If your connection is fine but restore is still slow, might be Backblaze-side throttling — rare but possible. Try off-peak hours.

**Restored files have wrong ownership:** restic preserves UID/GID from backup. If you've changed UIDs on the system (e.g., after reinstall where `tim` got UID 1001 instead of 1000), use `chown -R` after restore.

**"some files could not be restored"** warning: permissions or special files (device nodes, sockets). Usually safe to ignore for `/mnt/data` restores.

---

## Related runbooks

- [`backups-setup.md`](./backups-setup.md) — initial backup configuration
- [`test-restore.md`](./test-restore.md) — the scripted quarterly test
- [`recovery-usb-use.md`](./recovery-usb-use.md) — full box rehydration procedure
