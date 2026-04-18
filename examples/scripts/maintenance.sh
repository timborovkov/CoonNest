#!/bin/bash
#
# maintenance.sh — Weekly automated maintenance for RaccoonNest.
#
# Cron: 0 6 * * 0 (Sunday 06:00)
#
# Tasks:
#   1. Docker prune (images, containers, volumes — keeps named volumes)
#   2. Journal trim
#   3. apt autoremove
#   4. Refresh Ollama models per canonical list
#   5. Check B2 usage vs budget
#   6. Check Cloudflare DNS against committed baseline (drift detection — optional)
#   7. Refresh fwupdmgr, log firmware availability
#   8. Generate weekly report

set -euo pipefail

LOG="/var/log/raccoonnest-maintenance-$(date +%Y-%m-%d).log"
NTFY_URL="https://ntfy.sh/$(cat /root/.ntfy-topic)"
CONFIG="/root/.raccoonnest-config.json"

log()  { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" | tee -a "$LOG"; }
warn() { echo "$(date '+%Y-%m-%d %H:%M:%S') WARN: $*" | tee -a "$LOG"; }
notify() { curl -s -d "$1" "$NTFY_URL" > /dev/null || true; }

log "==================== Maintenance starting ===================="

# --- 1. Docker prune ---

log "[1/8] Docker prune..."
BEFORE=$(docker system df --format '{{.Size}}' | head -1)
docker system prune -af --filter "until=168h" >> "$LOG" 2>&1 || warn "docker prune had issues"
log "    pruned"

# --- 2. Journal trim ---

log "[2/8] Journal trim..."
journalctl --vacuum-time=14d >> "$LOG" 2>&1
log "    trimmed to 14d"

# --- 3. apt autoremove ---

log "[3/8] apt autoremove..."
DEBIAN_FRONTEND=noninteractive apt-get autoremove -y >> "$LOG" 2>&1 || warn "autoremove had issues"
log "    done"

# --- 4. Ollama model refresh (only on AI box) ---

if command -v ollama > /dev/null 2>&1; then
    log "[4/8] Ollama model refresh..."
    if [ -f "$CONFIG" ] && command -v jq > /dev/null 2>&1; then
        DESIRED=$(jq -r '.ai.ollama_models[]?' "$CONFIG" 2>/dev/null || echo "")
        if [ -n "$DESIRED" ]; then
            for model in $DESIRED; do
                log "    pulling: $model"
                ollama pull "$model" >> "$LOG" 2>&1 || warn "pull failed: $model"
            done
        else
            log "    no canonical model list in config; skipping"
        fi
    else
        log "    no config file; skipping"
    fi
else
    log "[4/8] Ollama not on this box; skipping"
fi

# --- 5. B2 usage vs budget ---

log "[5/8] B2 usage check..."
if [ -f /root/.restic-env ]; then
    source /root/.restic-env
    # Get repo size — restic stats is the cleanest way
    if SIZE_GB=$(restic -r b2:${B2_BUCKET}:/restic stats --mode raw-data 2>/dev/null | grep "Total Size:" | awk '{print $3}' | sed 's/G.*//'); then
        BUDGET_GB=600   # adjust per your plan; ntfy if exceeded
        log "    B2 usage: ${SIZE_GB}GB (budget ${BUDGET_GB}GB)"
        if [ -n "$SIZE_GB" ] && (( $(echo "$SIZE_GB > $BUDGET_GB * 0.8" | bc -l 2>/dev/null) )); then
            notify "RaccoonNest: B2 usage at ${SIZE_GB}GB (>80% of ${BUDGET_GB}GB budget)"
        fi
    else
        warn "could not get B2 stats"
    fi
else
    log "    no .restic-env; skipping"
fi

# --- 6. Cloudflare DNS drift (optional, low-priority — not implemented yet) ---

log "[6/8] DNS drift check: skipped (manual periodic check sufficient)"

# --- 7. Firmware updates available? ---

log "[7/8] Firmware update check..."
if command -v fwupdmgr > /dev/null 2>&1; then
    fwupdmgr refresh > /dev/null 2>&1 || true
    UPDATES=$(fwupdmgr get-updates --json 2>/dev/null | jq -r '.Devices[]?.Releases[]?.Version' 2>/dev/null | wc -l)
    if [ "$UPDATES" -gt 0 ]; then
        log "    $UPDATES firmware updates available — review with: sudo fwupdmgr get-updates"
        notify "RaccoonNest [$(hostname)]: $UPDATES firmware updates available"
    else
        log "    no firmware updates"
    fi
else
    log "    fwupdmgr not installed; skipping"
fi

# --- 8. Weekly report ---

log "==================== Maintenance complete ===================="
log "Report at $LOG"

notify "RaccoonNest weekly maintenance: OK ($(date '+%Y-%m-%d'))"
