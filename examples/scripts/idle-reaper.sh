#!/bin/bash
#
# idle-reaper.sh — stop on-demand services that have been idle past their threshold.
#
# Cron: 0 * * * * /root/scripts/idle-reaper.sh
#
# Reads /root/scripts/idle-config.yml.
# For each service, makes an HTTP check; if "idle" indicator hit and threshold passed, stops the service.
#
# State (last-active timestamp per service) cached at /var/lib/raccoonnest/idle-state/.
#
# This is best-effort. Worst case: service stays running an extra hour.

set -euo pipefail

CONFIG="/root/scripts/idle-config.yml"
STATE_DIR="/var/lib/raccoonnest/idle-state"
LOG="/var/log/raccoonnest-reaper.log"

mkdir -p "$STATE_DIR"

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" | tee -a "$LOG"; }

if [ ! -f "$CONFIG" ]; then
    log "No config at $CONFIG, exiting"
    exit 0
fi

if ! command -v yq > /dev/null 2>&1; then
    log "yq required, install per svc.sh notes"
    exit 1
fi

# For each service in config:
for svc in $(yq -r ".services | keys | .[]" "$CONFIG"); do
    container=$(docker ps --filter "name=$svc" --format "{{.Names}}" | head -1)
    if [ -z "$container" ]; then
        # Not running, nothing to do
        continue
    fi

    threshold_min=$(yq -r ".services.${svc}.idle_threshold_min" "$CONFIG")
    check_url=$(yq -r ".services.${svc}.url" "$CONFIG")
    check_type=$(yq -r ".services.${svc}.check" "$CONFIG")

    state_file="$STATE_DIR/$svc.lastactive"
    now=$(date +%s)

    # Determine "is service active right now" based on check type
    active=false
    case "$check_type" in
        http)
            # If URL responds with non-empty body containing data, consider active.
            # This is per-service; for ComfyUI /queue, an empty queue=idle.
            # Simplification: just check if URL responds at all and reset timer.
            # Real deployments customize per-service.
            if curl -sf --max-time 3 "$check_url" > /dev/null 2>&1; then
                active=true
            fi
            ;;
        http_with_auth)
            # Crafty needs token — skip if not configured
            log "$svc: http_with_auth not yet implemented, treating as active"
            active=true
            ;;
        *)
            log "$svc: unknown check type '$check_type'"
            continue
            ;;
    esac

    if [ "$active" = "true" ]; then
        # Update last-active timestamp
        echo "$now" > "$state_file"
    else
        # Check if last activity is past threshold
        if [ -f "$state_file" ]; then
            last=$(cat "$state_file")
            elapsed_min=$(( (now - last) / 60 ))

            if [ "$elapsed_min" -gt "$threshold_min" ]; then
                log "$svc: idle for ${elapsed_min} min (threshold ${threshold_min}), stopping"
                docker stop "$container" >> "$LOG" 2>&1 || log "$svc: stop failed"
            else
                # Still within threshold
                :
            fi
        else
            # No state yet — start the timer now (consider this the first idle observation)
            echo "$now" > "$state_file"
        fi
    fi
done
