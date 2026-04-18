#!/bin/bash
#
# power.sh — Remote power cycle for RaccoonNest boxes via Shelly Plug S local API.
#
# Smart plugs sit between the wall (or surge strip) and the UPS.
# Cycling the plug power-cycles UPS + box — useful when SSH is dead.
#
# Note: NO main-off option — turning off raccoonnest-main while SSH'd into it
# would kill your connection. Only cycle (off → wait → on) for main, because
# the auto-resume via BIOS "AC Power Recovery: Always On" brings it back.
# For AI-1, standalone off/on is fine since you can still reach main.

set -euo pipefail

# Configuration — override via env if you want
SHELLY_MAIN="${SHELLY_MAIN:-192.168.1.60}"
SHELLY_AI_1="${SHELLY_AI_1:-192.168.1.61}"
CYCLE_WAIT="${CYCLE_WAIT:-15}"   # seconds between off and on

usage() {
    cat <<EOF
Usage: $0 <command>

Commands:
  status        — show current state of all smart plugs
  main-cycle    — off, wait ${CYCLE_WAIT}s, on  (main box power-cycle)
  ai-1-off      — turn ai-1 off (use before long absences)
  ai-1-on       — turn ai-1 on
  ai-1-cycle    — off, wait ${CYCLE_WAIT}s, on  (recover hung ai-1)

(No main-off — cycling would kill your current SSH session safely,
but off alone would leave the main box down with no way to turn it back on remotely.)

Examples:
  $0 status
  $0 ai-1-cycle

Via SSH from anywhere:
  ssh tim@raccoonnest-main "sudo /root/scripts/power.sh ai-1-cycle"
EOF
}

plug_call() {
    local ip="$1"
    local endpoint="$2"
    curl -s --max-time 5 "http://$ip$endpoint" || {
        echo "ERROR: could not reach $ip" >&2
        return 1
    }
}

show_status() {
    for label in "main:$SHELLY_MAIN" "ai-1:$SHELLY_AI_1"; do
        name="${label%:*}"
        ip="${label#*:}"
        echo -n "  $name ($ip): "
        if result=$(plug_call "$ip" "/status" 2>/dev/null); then
            state=$(echo "$result" | jq -r '.relays[0].ison' 2>/dev/null || echo "unknown")
            power=$(echo "$result" | jq -r '.meters[0].power' 2>/dev/null || echo "?")
            echo "relay=$state power=${power}W"
        else
            echo "UNREACHABLE"
        fi
    done
}

cycle() {
    local ip="$1"
    local name="$2"
    echo "[$(date '+%H:%M:%S')] $name: turning OFF..."
    plug_call "$ip" "/relay/0?turn=off" > /dev/null
    echo "[$(date '+%H:%M:%S')] $name: waiting ${CYCLE_WAIT}s..."
    sleep "$CYCLE_WAIT"
    echo "[$(date '+%H:%M:%S')] $name: turning ON..."
    plug_call "$ip" "/relay/0?turn=on" > /dev/null
    echo "[$(date '+%H:%M:%S')] $name: cycle complete. Box should be booting (BIOS AC Power Recovery: Always On)."
}

case "${1:-}" in
    status)
        echo "=== Smart Plug Status ==="
        show_status
        ;;
    main-cycle)
        cycle "$SHELLY_MAIN" "raccoonnest-main"
        ;;
    ai-1-off)
        echo "[$(date '+%H:%M:%S')] ai-1: turning OFF..."
        plug_call "$SHELLY_AI_1" "/relay/0?turn=off" > /dev/null
        echo "[$(date '+%H:%M:%S')] ai-1: off."
        ;;
    ai-1-on)
        echo "[$(date '+%H:%M:%S')] ai-1: turning ON..."
        plug_call "$SHELLY_AI_1" "/relay/0?turn=on" > /dev/null
        echo "[$(date '+%H:%M:%S')] ai-1: on. Give it 30-60s to boot."
        ;;
    ai-1-cycle)
        cycle "$SHELLY_AI_1" "raccoonnest-ai-1"
        ;;
    -h|--help|help|"")
        usage
        ;;
    *)
        echo "Unknown command: $1" >&2
        usage >&2
        exit 1
        ;;
esac
