#!/bin/bash
#
# backup-status.sh — verify restic retention is being enforced.
#
# Run anytime: sudo /root/scripts/backup-status.sh
#
# Shows snapshot count per tag vs policy max, repo sizes, and free disk space.
# Exit code 0 if all tags within policy, 1 if any tag is over.
#
# See runbook: plan/60-runbooks/backup-retention.md

set -uo pipefail
source /root/.restic-env

# Per-tag policy maxes (matches backup.sh)
# These are upper bounds; actual snapshot counts are usually slightly lower
# because daily/weekly/monthly overlap on the same date.
declare -A POLICY_MAX=(
    ["immich"]=17
    ["files"]=14
    ["dbs"]=21
    ["coolify"]=13
    ["ai"]=11
    ["vault"]=24
    ["financial"]=30
    ["minecraft"]=9
    ["app-data"]=14
)

# Tolerance: a tag is OK if at-or-below policy + 2 (allows 1-day prune lag)
TOLERANCE=2

OVERALL_OK=0

check_repo() {
    local repo="$1"
    local label="$2"

    echo "=== $label ($repo) ==="

    if ! restic -r "$repo" snapshots --no-lock > /dev/null 2>&1; then
        echo "  Repo not reachable or locked — skipping"
        echo
        OVERALL_OK=1
        return
    fi

    # Get tag → count mapping
    declare -A counts
    while read -r line; do
        # Each line is one tag from one snapshot; count occurrences
        if [ -n "$line" ]; then
            counts["$line"]=$(( ${counts["$line"]:-0} + 1 ))
        fi
    done < <(restic -r "$repo" snapshots --json --no-lock 2>/dev/null \
              | jq -r '.[].tags[]?' 2>/dev/null)

    printf "  %-13s %-12s %-12s %s\n" "Tag" "Snapshots" "Policy max" "Status"
    printf "  %-13s %-12s %-12s %s\n" "---" "---------" "----------" "------"

    for tag in immich files dbs coolify ai vault financial minecraft app-data; do
        count=${counts[$tag]:-0}
        max=${POLICY_MAX[$tag]}
        max_with_tol=$((max + TOLERANCE))

        if [ "$count" -le "$max_with_tol" ]; then
            status="OK"
        else
            status="OVER (prune may have failed)"
            OVERALL_OK=1
        fi

        printf "  %-13s %-12s %-12s %s\n" "$tag" "$count" "$max" "$status"
    done
    echo
}

check_repo "/mnt/backup/restic" "Local repo"
check_repo "b2:tim-coonnest-backup:/restic" "B2 repo"

echo "=== Repo size ==="
LOCAL_SIZE=$(restic -r /mnt/backup/restic stats --no-lock --mode raw-data 2>/dev/null \
              | grep "Total Size" | awk '{print $3, $4}')
B2_SIZE=$(restic -r b2:tim-coonnest-backup:/restic stats --no-lock --mode raw-data 2>/dev/null \
           | grep "Total Size" | awk '{print $3, $4}')
echo "  Local: ${LOCAL_SIZE:-unknown}"
echo "  B2:    ${B2_SIZE:-unknown}"
echo

echo "=== Free space ==="
df -h /mnt/backup | awk 'NR==2 {printf "  /mnt/backup:  %s free of %s (%s used)\n", $4, $2, $5}'
df -h /mnt/data   | awk 'NR==2 {printf "  /mnt/data:    %s free of %s (%s used)\n", $4, $2, $5}'
echo

echo "=== Last backup run ==="
if [ -f /var/log/coonnest-backup.log ]; then
    LAST=$(grep "Backup OK" /var/log/coonnest-backup.log | tail -1)
    if [ -n "$LAST" ]; then
        echo "  $LAST"
    else
        echo "  No successful backup found in log — check /var/log/coonnest-backup.log"
        OVERALL_OK=1
    fi
else
    echo "  No backup log yet"
fi
echo

if [ "$OVERALL_OK" -eq 0 ]; then
    echo "All checks passed."
    exit 0
else
    echo "Some checks failed — see runbook: plan/60-runbooks/backup-retention.md"
    exit 1
fi
