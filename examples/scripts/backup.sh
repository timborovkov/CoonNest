#!/bin/bash
#
# backup.sh — RaccoonNest nightly backup.
#
# What it does:
#   1. Postgres dumps from all Coolify-managed DB containers
#   2. rsync important data from raccoonnest-ai-1 over tailnet (if alive)
#   3. restic backup to /mnt/backup/restic (local) with per-tag retention
#   4. restic backup to Backblaze B2 (same tagging, slightly reduced retention)
#   5. Apply forget --prune to keep storage stable
#   6. Clean stale DB dump files from disk
#   7. Notify success via ntfy; any failure → immediate ntfy
#
# Schedule: 03:00 nightly via root's crontab.
# On failure: exits non-zero; crontab sends an ntfy alert via the ERR trap below.

set -euo pipefail
source /root/.restic-env

LOG="/var/log/raccoonnest-backup.log"
NTFY_URL="https://ntfy.sh/$(cat /root/.ntfy-topic)"

log()   { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" | tee -a "$LOG"; }
notify_fail() {
    curl -s -d "RACCOONNEST BACKUP FAILED: $1 — see $LOG" "$NTFY_URL" || true
    exit 1
}
trap 'notify_fail "line $LINENO"' ERR

log "==================== Backup starting ===================="

# --- 1. Postgres dumps from Coolify-managed containers ---

mkdir -p /mnt/data/dbdumps
DATE=$(date +%Y%m%d)

# Dump every container whose image has postgres in it.
# Use each container's own POSTGRES_USER env var — the official postgres image
# only creates that superuser, not a separate `postgres` role. Our compose
# templates use service-specific users (calcom, forgejo, paperless, etc.).
for container in $(docker ps --filter "ancestor=postgres" --format "{{.Names}}" 2>/dev/null || true); do
    log "    dumping Postgres: $container"
    PG_USER=$(docker exec "$container" printenv POSTGRES_USER 2>/dev/null)
    PG_USER=${PG_USER:-postgres}
    if docker exec "$container" pg_dumpall -U "$PG_USER" 2>/dev/null | \
        gzip > "/mnt/data/dbdumps/${container}-${DATE}.sql.gz"; then
        log "    OK: /mnt/data/dbdumps/${container}-${DATE}.sql.gz (user=$PG_USER)"
    else
        log "    WARN: dump of $container failed (user=$PG_USER)"
    fi
done

# --- 2. rsync from raccoonnest-ai-1 if alive ---

if ping -c1 -W3 raccoonnest-ai-1 > /dev/null 2>&1; then
    log "    rsync from raccoonnest-ai-1..."
    for path in notebooks lora-outputs training-data; do
        mkdir -p "/mnt/data/ai-mirror/$path"
        rsync -az --delete --timeout=300 \
            "raccoonnest-ai-1:/mnt/data/$path/" "/mnt/data/ai-mirror/$path/" 2>>"$LOG" || \
            log "    WARN: rsync $path failed"
    done
    log "    rsync complete"
else
    log "    raccoonnest-ai-1 unreachable, skipping ai-mirror"
fi

# --- 3. Local restic backup, tagged ---

log "    local backups (restic → /mnt/backup/restic)..."

restic -r /mnt/backup/restic backup /mnt/data/immich/library --tag immich \
    --exclude='*.tmp' --exclude='*/cache/*' 2>&1 | tee -a "$LOG" > /dev/null
restic -r /mnt/backup/restic backup /mnt/data/sync --tag files 2>&1 | tee -a "$LOG" > /dev/null
restic -r /mnt/backup/restic backup /mnt/data/dbdumps --tag dbs 2>&1 | tee -a "$LOG" > /dev/null
restic -r /mnt/backup/restic backup /mnt/data/coolify --tag coolify 2>&1 | tee -a "$LOG" > /dev/null

if [ -d /mnt/data/ai-mirror ]; then
    restic -r /mnt/backup/restic backup /mnt/data/ai-mirror --tag ai 2>&1 | tee -a "$LOG" > /dev/null
fi

# Only back up vault if it's mounted (dedicated SSD typically unmounted)
if mountpoint -q /mnt/data/vault 2>/dev/null; then
    restic -r /mnt/backup/restic backup /mnt/data/vault --tag vault 2>&1 | tee -a "$LOG" > /dev/null
fi

restic -r /mnt/backup/restic backup /mnt/data/rotki /mnt/data/paperless --tag financial 2>&1 | tee -a "$LOG" > /dev/null

restic -r /mnt/backup/restic backup /mnt/data/minecraft --tag minecraft 2>&1 | tee -a "$LOG" > /dev/null

restic -r /mnt/backup/restic backup \
    /mnt/data/forgejo /mnt/data/calcom /mnt/data/openclaw \
    /mnt/data/nextjs-site /mnt/data/vaultwarden \
    --tag app-data 2>&1 | tee -a "$LOG" > /dev/null

# Per-tag retention + prune
log "    applying local retention..."
restic -r /mnt/backup/restic forget --tag immich    --keep-daily 7  --keep-weekly 4 --keep-monthly 6  --prune 2>&1 | tee -a "$LOG" > /dev/null
restic -r /mnt/backup/restic forget --tag files     --keep-daily 7  --keep-weekly 4 --keep-monthly 3  --prune 2>&1 | tee -a "$LOG" > /dev/null
restic -r /mnt/backup/restic forget --tag dbs       --keep-daily 14 --keep-weekly 4 --keep-monthly 3  --prune 2>&1 | tee -a "$LOG" > /dev/null
restic -r /mnt/backup/restic forget --tag coolify   --keep-daily 7  --keep-weekly 4 --keep-monthly 2  --prune 2>&1 | tee -a "$LOG" > /dev/null
restic -r /mnt/backup/restic forget --tag ai        --keep-daily 7  --keep-weekly 2 --keep-monthly 2  --prune 2>&1 | tee -a "$LOG" > /dev/null
restic -r /mnt/backup/restic forget --tag vault     --keep-daily 14 --keep-weekly 4 --keep-monthly 6  --prune 2>&1 | tee -a "$LOG" > /dev/null
restic -r /mnt/backup/restic forget --tag financial --keep-daily 14 --keep-weekly 4 --keep-monthly 12 --prune 2>&1 | tee -a "$LOG" > /dev/null
restic -r /mnt/backup/restic forget --tag minecraft --keep-daily 7  --keep-weekly 2                   --prune 2>&1 | tee -a "$LOG" > /dev/null
restic -r /mnt/backup/restic forget --tag app-data  --keep-daily 7  --keep-weekly 4 --keep-monthly 3  --prune 2>&1 | tee -a "$LOG" > /dev/null

# --- 4. B2 backup, same structure, shorter retention for bulky tags ---

log "    remote backups (restic → B2)..."

restic -r b2:${B2_BUCKET}:/restic backup /mnt/data/immich/library --tag immich \
    --exclude='*.tmp' --exclude='*/cache/*' --exclude='*/thumbs/*' --exclude='*/encoded-video/*' \
    2>&1 | tee -a "$LOG" > /dev/null
restic -r b2:${B2_BUCKET}:/restic backup /mnt/data/sync --tag files 2>&1 | tee -a "$LOG" > /dev/null
restic -r b2:${B2_BUCKET}:/restic backup /mnt/data/dbdumps --tag dbs 2>&1 | tee -a "$LOG" > /dev/null
restic -r b2:${B2_BUCKET}:/restic backup /mnt/data/coolify --tag coolify 2>&1 | tee -a "$LOG" > /dev/null

if [ -d /mnt/data/ai-mirror ]; then
    restic -r b2:${B2_BUCKET}:/restic backup /mnt/data/ai-mirror --tag ai 2>&1 | tee -a "$LOG" > /dev/null
fi

if mountpoint -q /mnt/data/vault 2>/dev/null; then
    restic -r b2:${B2_BUCKET}:/restic backup /mnt/data/vault --tag vault 2>&1 | tee -a "$LOG" > /dev/null
fi

restic -r b2:${B2_BUCKET}:/restic backup /mnt/data/rotki /mnt/data/paperless --tag financial 2>&1 | tee -a "$LOG" > /dev/null
restic -r b2:${B2_BUCKET}:/restic backup /mnt/data/minecraft --tag minecraft 2>&1 | tee -a "$LOG" > /dev/null
restic -r b2:${B2_BUCKET}:/restic backup \
    /mnt/data/forgejo /mnt/data/calcom /mnt/data/openclaw \
    /mnt/data/nextjs-site /mnt/data/vaultwarden \
    --tag app-data 2>&1 | tee -a "$LOG" > /dev/null

log "    applying B2 retention..."
restic -r b2:${B2_BUCKET}:/restic forget --tag immich    --keep-daily 7  --keep-weekly 4 --keep-monthly 6  --prune 2>&1 | tee -a "$LOG" > /dev/null
restic -r b2:${B2_BUCKET}:/restic forget --tag files     --keep-daily 7  --keep-weekly 4 --keep-monthly 3  --prune 2>&1 | tee -a "$LOG" > /dev/null
restic -r b2:${B2_BUCKET}:/restic forget --tag dbs       --keep-daily 14 --keep-weekly 4 --keep-monthly 3  --prune 2>&1 | tee -a "$LOG" > /dev/null
restic -r b2:${B2_BUCKET}:/restic forget --tag coolify   --keep-daily 7  --keep-weekly 4 --keep-monthly 2  --prune 2>&1 | tee -a "$LOG" > /dev/null
restic -r b2:${B2_BUCKET}:/restic forget --tag ai        --keep-daily 7  --keep-weekly 2 --keep-monthly 2  --prune 2>&1 | tee -a "$LOG" > /dev/null
restic -r b2:${B2_BUCKET}:/restic forget --tag vault     --keep-daily 14 --keep-weekly 4 --keep-monthly 6  --prune 2>&1 | tee -a "$LOG" > /dev/null
restic -r b2:${B2_BUCKET}:/restic forget --tag financial --keep-daily 14 --keep-weekly 4 --keep-monthly 12 --prune 2>&1 | tee -a "$LOG" > /dev/null
restic -r b2:${B2_BUCKET}:/restic forget --tag minecraft --keep-daily 7  --keep-weekly 2                   --prune 2>&1 | tee -a "$LOG" > /dev/null
restic -r b2:${B2_BUCKET}:/restic forget --tag app-data  --keep-daily 7  --keep-weekly 4 --keep-monthly 3  --prune 2>&1 | tee -a "$LOG" > /dev/null

# --- 5. Clean old DB dump files from disk (restic still has them) ---

log "    cleaning old DB dumps from disk..."
find /mnt/data/dbdumps -name "*.sql.gz" -mtime +30 -delete 2>>"$LOG" || true

# --- 6. Disk usage summary ---

log "    disk usage:"
log "    - /mnt/data: $(df -h /mnt/data | awk 'NR==2 {print $3 " used / " $2 " total (" $5 ")"}')"
log "    - /mnt/backup: $(df -h /mnt/backup | awk 'NR==2 {print $3 " used / " $2 " total (" $5 ")"}')"

# --- 7. Done ---

log "==================== Backup OK ===================="
curl -s -d "RaccoonNest backup OK $(date '+%Y-%m-%d %H:%M')" "$NTFY_URL" > /dev/null || true
