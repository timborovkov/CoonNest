#!/bin/bash
#
# status.sh — Quick health overview of this box.
# Run on any RaccoonNest box for a one-screen summary.

set -euo pipefail

# Colors
CR='\033[0;31m'  # red
CG='\033[0;32m'  # green
CY='\033[0;33m'  # yellow
CB='\033[0;34m'  # blue
CC='\033[0;36m'  # cyan
C0='\033[0m'

HOSTNAME=$(hostname)

echo
echo -e "${CC}============================${C0}"
echo -e "${CC}  RaccoonNest Status: $HOSTNAME${C0}"
echo -e "${CC}============================${C0}"
echo

# --- Uptime ---
UPTIME=$(uptime -p)
echo -e "${CB}uptime${C0}: $UPTIME"

# --- Load + CPU ---
LOAD=$(cut -d' ' -f1-3 /proc/loadavg)
CORES=$(nproc)
echo -e "${CB}load${C0}: $LOAD (over $CORES cores)"

# --- Memory ---
MEM=$(free -h | awk 'NR==2 {print $3 "/" $2 " used"}')
echo -e "${CB}memory${C0}: $MEM"

# --- Disk ---
echo -e "${CB}disks${C0}:"
for mnt in / /mnt/data /mnt/backup; do
    if mountpoint -q "$mnt" 2>/dev/null || [ "$mnt" = "/" ]; then
        df -h "$mnt" | awk -v m="$mnt" 'NR==2 {
            pct=$5; gsub(/%/, "", pct);
            color=(pct > 85) ? "\033[0;31m" : (pct > 70) ? "\033[0;33m" : "\033[0;32m";
            printf "  %-16s %s%s/%s (%s)\033[0m\n", m, color, $3, $2, $5
        }'
    fi
done

# --- Tailscale ---
echo -ne "${CB}tailscale${C0}: "
if command -v tailscale > /dev/null 2>&1 && tailscale status > /dev/null 2>&1; then
    TS_IP=$(tailscale ip -4 2>/dev/null | head -1)
    echo -e "${CG}online${C0} ($TS_IP)"
else
    echo -e "${CR}offline or not installed${C0}"
fi

# --- Docker ---
echo -ne "${CB}docker${C0}: "
if command -v docker > /dev/null 2>&1; then
    RUNNING=$(docker ps -q 2>/dev/null | wc -l)
    TOTAL=$(docker ps -aq 2>/dev/null | wc -l)
    echo -e "${CG}$RUNNING running${C0} / $TOTAL total"
else
    echo -e "${CR}not installed${C0}"
fi

# --- GPU (only if present) ---
if command -v nvidia-smi > /dev/null 2>&1; then
    echo -ne "${CB}gpu${C0}: "
    GPU_INFO=$(nvidia-smi --query-gpu=name,temperature.gpu,utilization.gpu,memory.used,memory.total --format=csv,noheader,nounits 2>/dev/null | head -1)
    if [ -n "$GPU_INFO" ]; then
        echo "$GPU_INFO"
    else
        echo -e "${CR}nvidia-smi failed${C0}"
    fi
fi

# --- Ollama (only if present) ---
if command -v ollama > /dev/null 2>&1 && curl -s --max-time 2 http://localhost:11434/api/tags > /dev/null 2>&1; then
    MODELS=$(curl -s http://localhost:11434/api/tags | jq -r '.models | length' 2>/dev/null)
    echo -e "${CB}ollama${C0}: ${CG}up${C0} ($MODELS models loaded)"
fi

# --- Last backup (only check if log exists, i.e. we're probably main) ---
if [ -f /var/log/raccoonnest-backup.log ]; then
    LAST=$(tail -100 /var/log/raccoonnest-backup.log 2>/dev/null | grep -E "Backup OK|BACKUP FAILED" | tail -1)
    if [ -n "$LAST" ]; then
        if echo "$LAST" | grep -q "OK"; then
            echo -e "${CB}last backup${C0}: ${CG}$LAST${C0}"
        else
            echo -e "${CB}last backup${C0}: ${CR}$LAST${C0}"
        fi
    else
        echo -e "${CB}last backup${C0}: ${CY}no recent record${C0}"
    fi
fi

# --- Temperature (only if sensors available) ---
if command -v sensors > /dev/null 2>&1; then
    CPU_TEMP=$(sensors 2>/dev/null | grep -E "Package id 0|Tctl" | head -1 | awk '{print $4}' | tr -d '+')
    if [ -n "$CPU_TEMP" ]; then
        echo -e "${CB}cpu temp${C0}: $CPU_TEMP"
    fi
fi

echo
