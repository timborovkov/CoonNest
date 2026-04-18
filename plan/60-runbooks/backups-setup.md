# Runbook: Backups Setup (restic + Backblaze B2)

**Last updated:** 2026-04-18
**Applies to:** Initial backup configuration on `raccoonnest-main`
**Estimated time:** 45 minutes
**Prerequisites:** `raccoonnest-main` operational, `/mnt/data` mounted, `/mnt/backup` mounted, services running (or at least directories created)

## Overview

Two layers in parallel:
1. **restic** → `/mnt/backup/restic` (local USB) and `b2:tim-raccoonnest-backup:/restic` (B2)
2. **Coolify's own S3 backups** → `b2:tim-raccoonnest-backup:/coolify/` — configured in Coolify settings

This runbook covers layer 1. Layer 2 is configured in [`coolify-setup.md`](./coolify-setup.md).

## Retention policy (canonical)

Every dataset gets a tag and bounded retention. After each nightly backup, `restic forget --prune` removes snapshots beyond the policy, so storage cannot grow forever.

| Tag | What | Daily | Weekly | Monthly | Total snapshots | Why |
|---|---|---|---|---|---|---|
| `immich` | Photos / videos | 7 | 4 | 6 | ~17 | Photos rarely change once added; restic dedup means storage ≈ library size + small overhead |
| `files` | Syncthing folders | 7 | 4 | 3 | ~14 | Active editing; quarter of recovery |
| `dbs` | Postgres dumps | 14 | 4 | 3 | ~21 | Daily churn; need point-in-time |
| `coolify` | Coolify state | 7 | 4 | 2 | ~13 | Coolify has its own backup; this is disaster recovery |
| `ai` | AI box configs (models excluded) | 7 | 2 | 2 | ~11 | Models re-pullable from Ollama; just configs matter |
| `vault` | Vaultwarden DB + attachments | 14 | 4 | 6 | ~24 | Critical → longer rollback window |
| `financial` | Paperless + Rotki + future invoicing | 14 | 4 | 12 | ~30 | Multi-year record-retention requirements are satisfied by the latest snapshot always containing the full data set, not by 84 historical versions |
| `minecraft` | World saves | 7 | 2 | — | ~9 | Just a game |
| `app-data` | Forgejo, Cal.com, OpenClaw, Next.js, Homarr, LibreChat | 7 | 4 | 3 | ~14 | Routine recovery |

**Why these numbers:** restic deduplicates chunks across snapshots, so 24 snapshots of a 50 MB DB doesn't take 1.2 GB — it takes ~150 MB. But duplicating beyond a few months returns nothing useful: if you need a snapshot from 18 months ago, you almost certainly don't really need it. The policy keeps recent rollback granularity (last 2 weeks daily) and a sensible long-term tail.

**Storage projection at steady state** (rough — depends heavily on photo library size):
- Local restic repo: 200-400 GB on the external backup drive
- B2 repo: 200-500 GB
- Both reach a plateau within ~6 months of operation, then grow only with new content

## Step 1: Install restic

```bash
sudo apt install -y restic
```

Check version (should be ≥0.16):
```bash
restic version
```

## Step 2: Backblaze B2 setup

### 2.1 Create account

`backblaze.com/b2` → sign up. Free tier gives 10 GB storage / 1 GB daily download — useful for testing. You'll exceed this; expect ~€2-5/month for ~300-600 GB.

### 2.2 Create bucket

1. B2 dashboard → Buckets → Create a Bucket
2. Name: `tim-raccoonnest-backup` (globally unique — might need a variation)
3. Files in Bucket: **Private**
4. Default Encryption: **Enable (SSE-B2)** — encryption at rest managed by Backblaze; restic also encrypts so this is belt-and-braces
5. Object Lock: **Enable**, set to **Governance mode** with minimum retention 7 days. This prevents accidental deletion via restic bugs or credential compromise, while still letting you remove old snapshots legitimately.

### 2.3 Create application key

1. B2 → App Keys → Add a New Application Key
2. Name: `raccoonnest-main-restic`
3. Bucket: select `tim-raccoonnest-backup` only (not "all buckets")
4. Type of Access: **Read and Write**
5. File name prefix: empty
6. Duration: blank (no expiry — rotate manually every 12 months)
7. Create. Copy `keyID` and `applicationKey` immediately (shown once). Paste into Vaultwarden.

## Step 3: Create restic passphrase

This is what encrypts the restic repository (on top of B2's encryption). **Generate a strong random one and save in Vaultwarden**.

```bash
# Generate
openssl rand -base64 32
```

Copy output. **Paste into Vaultwarden as "restic-repo-passphrase".** Also print on paper for the sealed envelope.

Save locally:
```bash
echo "PASTE_THE_PASSPHRASE_HERE" | sudo tee /root/.restic-pass
sudo chmod 600 /root/.restic-pass
```

## Step 4: Set up environment file

```bash
sudo vim /root/.restic-env
```

Paste:
```bash
export B2_ACCOUNT_ID="your-keyID-from-step-2.3"
export B2_ACCOUNT_KEY="your-applicationKey-from-step-2.3"
export RESTIC_PASSWORD_FILE=/root/.restic-pass
```

```bash
sudo chmod 600 /root/.restic-env
```

## Step 5: Initialize both repos

```bash
# Local
sudo -E restic -r /mnt/backup/restic init
# Outputs: "created restic repository ..." — note the restic version

# B2 (needs env vars)
sudo bash -c 'source /root/.restic-env && restic -r b2:tim-raccoonnest-backup:/restic init'
# Outputs similar success message
```

## Step 6: Test with a small backup

```bash
# Make a test file
echo "backup test $(date)" | sudo tee /mnt/data/backup-test.txt

# Local backup
sudo -E restic -r /mnt/backup/restic backup /mnt/data/backup-test.txt

# B2 backup
sudo bash -c 'source /root/.restic-env && restic -r b2:tim-raccoonnest-backup:/restic backup /mnt/data/backup-test.txt'

# List snapshots
sudo -E restic -r /mnt/backup/restic snapshots
sudo bash -c 'source /root/.restic-env && restic -r b2:tim-raccoonnest-backup:/restic snapshots'

# Cleanup test file
sudo rm /mnt/data/backup-test.txt
```

Both should show one snapshot each.

## Step 7: The backup script

```bash
sudo mkdir -p /root/scripts
sudo vim /root/scripts/backup.sh
```

Paste:

```bash
#!/bin/bash
# RaccoonNest nightly backup — restic to local + B2, with per-tag retention.
set -euo pipefail
source /root/.restic-env

LOG="/var/log/raccoonnest-backup.log"
NTFY="https://ntfy.sh/$(cat /root/.ntfy-topic)"

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" | tee -a "$LOG"; }
notify_fail() {
    curl -s -d "RACCOONNEST BACKUP FAILED: $1" "$NTFY" || true
    exit 1
}
trap 'notify_fail "line $LINENO"' ERR

log "=== Backup starting ==="

# 1. Postgres dumps from Coolify-managed containers
mkdir -p /mnt/data/dbdumps
for container in $(docker ps --filter "ancestor=postgres" --format "{{.Names}}" 2>/dev/null || true); do
    log "Dumping Postgres: $container"
    docker exec "$container" pg_dumpall -U postgres 2>/dev/null | \
        gzip > "/mnt/data/dbdumps/${container}-$(date +%Y%m%d).sql.gz" || \
        log "Warn: dump of $container failed"
done

# 2. Pull raccoonnest-ai-1 important data over tailnet (if AI-1 online)
if ping -c1 -W3 raccoonnest-ai-1 > /dev/null 2>&1; then
    log "rsync from raccoonnest-ai-1"
    rsync -avz --delete raccoonnest-ai-1:/mnt/data/notebooks/     /mnt/data/ai-mirror/notebooks/     2>/dev/null || true
    rsync -avz --delete raccoonnest-ai-1:/mnt/data/lora-outputs/  /mnt/data/ai-mirror/lora-outputs/  2>/dev/null || true
    rsync -avz --delete raccoonnest-ai-1:/mnt/data/training-data/ /mnt/data/ai-mirror/training-data/ 2>/dev/null || true
else
    log "raccoonnest-ai-1 unreachable, skipping ai-mirror sync"
fi

# 3. Local backup — tagged snapshots
log "Local backup starting"
restic -r /mnt/backup/restic backup /mnt/data/immich/library --tag immich \
    --exclude='*.tmp' --exclude='*/cache/*' 2>&1 | tee -a "$LOG"
restic -r /mnt/backup/restic backup /mnt/data/sync --tag files 2>&1 | tee -a "$LOG"
restic -r /mnt/backup/restic backup /mnt/data/dbdumps --tag dbs 2>&1 | tee -a "$LOG"
restic -r /mnt/backup/restic backup /mnt/data/coolify --tag coolify 2>&1 | tee -a "$LOG"
restic -r /mnt/backup/restic backup /mnt/data/ai-mirror --tag ai 2>&1 | tee -a "$LOG"
restic -r /mnt/backup/restic backup /mnt/data/vault --tag vault 2>&1 | tee -a "$LOG"
restic -r /mnt/backup/restic backup /mnt/data/rotki /mnt/data/paperless --tag financial 2>&1 | tee -a "$LOG"
restic -r /mnt/backup/restic backup /mnt/data/minecraft --tag minecraft 2>&1 | tee -a "$LOG"
restic -r /mnt/backup/restic backup /mnt/data/forgejo /mnt/data/calcom /mnt/data/openclaw /mnt/data/nextjs-site /mnt/data/vaultwarden --tag app-data 2>&1 | tee -a "$LOG"

# 4. Apply per-tag retention — bounded, never grows unbounded
restic -r /mnt/backup/restic forget --tag immich    --keep-daily 7  --keep-weekly 4 --keep-monthly 6  --prune
restic -r /mnt/backup/restic forget --tag files     --keep-daily 7  --keep-weekly 4 --keep-monthly 3  --prune
restic -r /mnt/backup/restic forget --tag dbs       --keep-daily 14 --keep-weekly 4 --keep-monthly 3  --prune
restic -r /mnt/backup/restic forget --tag coolify   --keep-daily 7  --keep-weekly 4 --keep-monthly 2  --prune
restic -r /mnt/backup/restic forget --tag ai        --keep-daily 7  --keep-weekly 2 --keep-monthly 2  --prune
restic -r /mnt/backup/restic forget --tag vault     --keep-daily 14 --keep-weekly 4 --keep-monthly 6  --prune
restic -r /mnt/backup/restic forget --tag financial --keep-daily 14 --keep-weekly 4 --keep-monthly 12 --prune
restic -r /mnt/backup/restic forget --tag minecraft --keep-daily 7  --keep-weekly 2                   --prune
restic -r /mnt/backup/restic forget --tag app-data  --keep-daily 7  --keep-weekly 4 --keep-monthly 3  --prune

# 5. B2 backup (same structure, slightly shorter retention for bulky tags)
log "B2 backup starting"
restic -r b2:tim-raccoonnest-backup:/restic backup /mnt/data/immich/library --tag immich \
    --exclude='*.tmp' --exclude='*/cache/*' --exclude='*/thumbs/*' --exclude='*/encoded-video/*' 2>&1 | tee -a "$LOG"
restic -r b2:tim-raccoonnest-backup:/restic backup /mnt/data/sync --tag files 2>&1 | tee -a "$LOG"
restic -r b2:tim-raccoonnest-backup:/restic backup /mnt/data/dbdumps --tag dbs 2>&1 | tee -a "$LOG"
restic -r b2:tim-raccoonnest-backup:/restic backup /mnt/data/coolify --tag coolify 2>&1 | tee -a "$LOG"
restic -r b2:tim-raccoonnest-backup:/restic backup /mnt/data/ai-mirror --tag ai 2>&1 | tee -a "$LOG"
restic -r b2:tim-raccoonnest-backup:/restic backup /mnt/data/vault --tag vault 2>&1 | tee -a "$LOG"
restic -r b2:tim-raccoonnest-backup:/restic backup /mnt/data/rotki /mnt/data/paperless --tag financial 2>&1 | tee -a "$LOG"
restic -r b2:tim-raccoonnest-backup:/restic backup /mnt/data/minecraft --tag minecraft 2>&1 | tee -a "$LOG"
restic -r b2:tim-raccoonnest-backup:/restic backup /mnt/data/forgejo /mnt/data/calcom /mnt/data/openclaw /mnt/data/nextjs-site /mnt/data/vaultwarden --tag app-data 2>&1 | tee -a "$LOG"

restic -r b2:tim-raccoonnest-backup:/restic forget --tag immich    --keep-daily 7  --keep-weekly 4 --keep-monthly 6  --prune
restic -r b2:tim-raccoonnest-backup:/restic forget --tag files     --keep-daily 7  --keep-weekly 4 --keep-monthly 3  --prune
restic -r b2:tim-raccoonnest-backup:/restic forget --tag dbs       --keep-daily 14 --keep-weekly 4 --keep-monthly 3  --prune
restic -r b2:tim-raccoonnest-backup:/restic forget --tag coolify   --keep-daily 7  --keep-weekly 4 --keep-monthly 2  --prune
restic -r b2:tim-raccoonnest-backup:/restic forget --tag ai        --keep-daily 7  --keep-weekly 2 --keep-monthly 2  --prune
restic -r b2:tim-raccoonnest-backup:/restic forget --tag vault     --keep-daily 14 --keep-weekly 4 --keep-monthly 6  --prune
restic -r b2:tim-raccoonnest-backup:/restic forget --tag financial --keep-daily 14 --keep-weekly 4 --keep-monthly 12 --prune
restic -r b2:tim-raccoonnest-backup:/restic forget --tag minecraft --keep-daily 7  --keep-weekly 2                   --prune
restic -r b2:tim-raccoonnest-backup:/restic forget --tag app-data  --keep-daily 7  --keep-weekly 4 --keep-monthly 3  --prune

# 6. Clean old DB dumps from disk (restic still has them)
find /mnt/data/dbdumps -name "*.sql.gz" -mtime +30 -delete

log "=== Backup OK ==="
curl -s -d "RaccoonNest backup OK $(date '+%Y-%m-%d %H:%M')" "$NTFY" > /dev/null || true
```

Make executable:
```bash
sudo chmod +x /root/scripts/backup.sh
```

## Step 8: Set up ntfy topic

```bash
# Generate a random topic (~20 chars)
openssl rand -hex 10
```

Copy output. That's your ntfy topic. Install ntfy app on phone, subscribe to `tim-raccoonnest-<topic>`.

```bash
echo "tim-raccoonnest-<your-topic>" | sudo tee /root/.ntfy-topic
sudo chmod 600 /root/.ntfy-topic
```

Test:
```bash
curl -d "RaccoonNest ntfy test" "https://ntfy.sh/$(cat /root/.ntfy-topic)"
```

Should buzz your phone.

## Step 9: Run the backup once manually

```bash
sudo /root/scripts/backup.sh
```

Expect this to take 10-30 minutes first time (initial upload to B2).

Verify it succeeded:
```bash
tail /var/log/raccoonnest-backup.log
# Should end with "=== Backup OK ==="

sudo -E restic -r /mnt/backup/restic snapshots
# Should show multiple snapshots, one per tag
```

## Step 10: Cron the script

```bash
sudo crontab -e
```

Add:
```
# Nightly RaccoonNest backup at 03:00
0 3 * * * /root/scripts/backup.sh
```

Save and exit.

Verify:
```bash
sudo crontab -l
```

## Step 11: Run the restore test

Don't consider backups working until you've restored something.

```bash
# Restore a file to /tmp and diff it
mkdir -p /tmp/restore-test
TEST_FILE=$(find /mnt/data/sync -type f | head -1)

if [ -n "$TEST_FILE" ]; then
    sudo -E restic -r /mnt/backup/restic restore latest \
        --target /tmp/restore-test \
        --include "$TEST_FILE"
    
    diff "$TEST_FILE" "/tmp/restore-test${TEST_FILE}" && echo "✓ LOCAL restore test PASSED"
    
    sudo -E restic -r b2:tim-raccoonnest-backup:/restic restore latest \
        --target /tmp/restore-test-b2 \
        --include "$TEST_FILE" 2>&1
    
    diff "$TEST_FILE" "/tmp/restore-test-b2${TEST_FILE}" && echo "✓ B2 restore test PASSED"
fi

sudo rm -rf /tmp/restore-test /tmp/restore-test-b2
```

Both should print "PASSED".

## Step 12: Document

Update `plan/50-credentials.md`:
- B2 bucket name: `tim-raccoonnest-backup`
- B2 keyID location: Vaultwarden
- restic passphrase location: Vaultwarden + sealed envelope
- ntfy topic location: `/root/.ntfy-topic` on raccoonnest-main + Vaultwarden

Commit CHANGELOG.md entry.

## Verification checklist

- [ ] restic repos initialized on both local and B2
- [ ] Backup script runs end-to-end without errors
- [ ] Snapshots listable via `restic snapshots` on both repos
- [ ] Restore test passes (file content matches original) for both local and B2
- [ ] Cron scheduled for 03:00 nightly
- [ ] ntfy topic generates push notifications on phone
- [ ] Secrets documented in `plan/50-credentials.md`

## Maintenance

- **Monthly:** spot-check `/var/log/raccoonnest-backup.log` for any warnings
- **Quarterly:** run full restore test (`test-restore.md` runbook)
- **Yearly:** rotate B2 application key
- **Yearly:** verify B2 bucket still has Object Lock enabled
- **After major changes:** run backup.sh manually after any structural change to `/mnt/data`

## Related runbooks

- [`restore-from-backup.md`](./restore-from-backup.md)
- [`test-restore.md`](./test-restore.md)
- [`coolify-setup.md`](./coolify-setup.md) — configures Coolify's parallel backup layer
