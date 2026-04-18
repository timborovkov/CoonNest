# Runbook: Quarterly Restore Test

**Last updated:** 2026-04-18
**Frequency:** Every 3 months (calendar reminder)
**Time:** 15 min
**Prerequisites:** Backups running per `backups-setup.md`

## Why

Backups you haven't restored aren't backups. This scripted check verifies both the local repo and B2 can actually produce working files.

## The script

Save as `/root/scripts/test-restore.sh`:

```bash
#!/bin/bash
set -euo pipefail
source /root/.restic-env

LOG="/var/log/raccoonnest-test-restore.log"
NTFY="https://ntfy.sh/$(cat /root/.ntfy-topic)"

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" | tee -a "$LOG"; }

# Pick a random small file from sync
TEST_FILE=$(find /mnt/data/sync -type f -size -1M 2>/dev/null | shuf -n 1)
if [ -z "$TEST_FILE" ]; then
    log "No test file found"; exit 1
fi

ORIG_HASH=$(sha256sum "$TEST_FILE" | cut -d' ' -f1)
log "Testing restore of: $TEST_FILE (hash: $ORIG_HASH)"

# Test local repo
rm -rf /tmp/restore-test-local
mkdir -p /tmp/restore-test-local
restic -r /mnt/backup/restic restore latest --target /tmp/restore-test-local --include "$TEST_FILE" >/dev/null
LOCAL_HASH=$(sha256sum "/tmp/restore-test-local${TEST_FILE}" | cut -d' ' -f1)
[ "$LOCAL_HASH" = "$ORIG_HASH" ] && log "LOCAL: PASS" || { log "LOCAL: FAIL"; curl -s -d "RaccoonNest LOCAL restore test FAILED" "$NTFY"; exit 1; }

# Test B2 repo
rm -rf /tmp/restore-test-b2
mkdir -p /tmp/restore-test-b2
restic -r b2:tim-raccoonnest-backup:/restic restore latest --target /tmp/restore-test-b2 --include "$TEST_FILE" >/dev/null
B2_HASH=$(sha256sum "/tmp/restore-test-b2${TEST_FILE}" | cut -d' ' -f1)
[ "$B2_HASH" = "$ORIG_HASH" ] && log "B2: PASS" || { log "B2: FAIL"; curl -s -d "RaccoonNest B2 restore test FAILED" "$NTFY"; exit 1; }

# Restic repo integrity check (B2, 5% read)
log "Running restic check --read-data-subset=5%"
restic -r b2:tim-raccoonnest-backup:/restic check --read-data-subset=5% >/dev/null && log "INTEGRITY: PASS" || { log "INTEGRITY: FAIL"; curl -s -d "RaccoonNest restic integrity FAILED" "$NTFY"; exit 1; }

# Cleanup
rm -rf /tmp/restore-test-local /tmp/restore-test-b2

curl -s -d "RaccoonNest quarterly restore test PASSED" "$NTFY"
log "=== ALL PASS ==="
```

```bash
sudo chmod +x /root/scripts/test-restore.sh
```

## Manual quarterly run

On the 1st of Jan / Apr / Jul / Oct:
```bash
sudo /root/scripts/test-restore.sh
```

Log result in `CHANGELOG.md`:
```
## 2026-XX-XX — Quarterly restore test
- Local: PASS / B2: PASS / Integrity (5% read): PASS
```

Commit + push.

## Calendar reminder

Set recurring reminder in your phone: "RaccoonNest restore test" on the 1st of Jan/Apr/Jul/Oct at 09:00.

## If a test fails

Don't ignore. Options:
1. **LOCAL fail only:** check backup drive health (`sudo smartctl -a /dev/sdb`). Re-run backup.
2. **B2 fail only:** check B2 creds, bucket state, network. Unlikely at B2's uptime.
3. **INTEGRITY fail:** restic detected corruption. Run `restic check --read-data` (full scan, slow). If confirmed corruption: `restic rebuild-index` then re-backup full.
4. Either way: open a new file in `plan/80-postmortems/` documenting what happened and resolution.
