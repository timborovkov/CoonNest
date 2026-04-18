#!/bin/bash
#
# test-restore.sh — Quarterly restore verification.
#
# Picks a random small file from sync, restores from local repo and from B2,
# compares SHA256 hashes, runs restic integrity check on B2.
#
# On success: ntfy "PASSED" notification.
# On failure: ntfy failure + exit non-zero.

set -euo pipefail
source /root/.restic-env

LOG="/var/log/coonnest-test-restore.log"
NTFY_URL="https://ntfy.sh/$(cat /root/.ntfy-topic)"

log()   { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" | tee -a "$LOG"; }
fail_test() {
    curl -s -d "CoonNest restore test FAILED: $1" "$NTFY_URL" > /dev/null || true
    exit 1
}

log "==================== Restore test starting ===================="

# Pick a random small file
TEST_FILE=$(find /mnt/data/sync -type f -size -1M 2>/dev/null | shuf -n 1 || true)
if [ -z "$TEST_FILE" ]; then
    log "No suitable test file under /mnt/data/sync (need any file <1MB)"
    fail_test "no test file available"
fi

ORIG_HASH=$(sha256sum "$TEST_FILE" | cut -d' ' -f1)
log "Test file: $TEST_FILE"
log "SHA256: $ORIG_HASH"

# --- Test LOCAL restic repo ---

log "    restoring from local repo..."
rm -rf /tmp/restore-test-local
mkdir -p /tmp/restore-test-local
restic -r /mnt/backup/restic restore latest --target /tmp/restore-test-local --include "$TEST_FILE" > /dev/null 2>&1 || \
    fail_test "local restore command errored"

if [ ! -f "/tmp/restore-test-local${TEST_FILE}" ]; then
    fail_test "local restore did not produce the expected file"
fi

LOCAL_HASH=$(sha256sum "/tmp/restore-test-local${TEST_FILE}" | cut -d' ' -f1)
if [ "$LOCAL_HASH" = "$ORIG_HASH" ]; then
    log "    LOCAL: PASS"
else
    log "    LOCAL: FAIL (hash mismatch: got $LOCAL_HASH)"
    fail_test "local hash mismatch"
fi

# --- Test B2 restic repo ---

log "    restoring from B2..."
rm -rf /tmp/restore-test-b2
mkdir -p /tmp/restore-test-b2
restic -r b2:tim-coonnest-backup:/restic restore latest --target /tmp/restore-test-b2 --include "$TEST_FILE" > /dev/null 2>&1 || \
    fail_test "B2 restore command errored"

if [ ! -f "/tmp/restore-test-b2${TEST_FILE}" ]; then
    fail_test "B2 restore did not produce expected file"
fi

B2_HASH=$(sha256sum "/tmp/restore-test-b2${TEST_FILE}" | cut -d' ' -f1)
if [ "$B2_HASH" = "$ORIG_HASH" ]; then
    log "    B2: PASS"
else
    log "    B2: FAIL (hash mismatch: got $B2_HASH)"
    fail_test "B2 hash mismatch"
fi

# --- Restic integrity check (5% of B2 data, not the whole thing) ---

log "    running restic check --read-data-subset=5% on B2..."
if restic -r b2:tim-coonnest-backup:/restic check --read-data-subset=5% > /dev/null 2>&1; then
    log "    INTEGRITY: PASS"
else
    log "    INTEGRITY: FAIL"
    fail_test "restic integrity check failed"
fi

# --- Cleanup ---

rm -rf /tmp/restore-test-local /tmp/restore-test-b2

# --- Success ---

log "==================== ALL PASS ===================="
curl -s -d "CoonNest quarterly restore test PASSED ($(date '+%Y-%m-%d'))" "$NTFY_URL" > /dev/null || true
