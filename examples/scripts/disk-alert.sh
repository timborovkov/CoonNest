#!/bin/bash
#
# disk-alert.sh — Hourly cron check for disk usage.
# Alerts via ntfy if any monitored mount is over threshold.

set -euo pipefail

THRESHOLD="${THRESHOLD:-85}"
NTFY_URL="https://ntfy.sh/$(cat /root/.ntfy-topic)"
HOSTNAME=$(hostname)

MOUNTS=(
    "/"
    "/mnt/data"
    "/mnt/backup"
)

for mount in "${MOUNTS[@]}"; do
    if mountpoint -q "$mount" 2>/dev/null; then
        USE=$(df "$mount" | awk 'NR==2 {gsub(/%/, "", $5); print int($5)}')
        if [ "$USE" -gt "$THRESHOLD" ]; then
            curl -s -d "[$HOSTNAME] Disk $mount at ${USE}% (threshold $THRESHOLD%)" "$NTFY_URL" > /dev/null || true
        fi
    fi
done
