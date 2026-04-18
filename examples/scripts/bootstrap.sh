#!/bin/bash
#
# RaccoonNest bootstrap dispatcher.
#
# Runs on a freshly installed Ubuntu Server 24.04 LTS box.
# Reads encrypted config + secrets, delegates to the right sub-script.
#
# Prerequisites:
#   - Fresh Ubuntu install with ssh user created, sudo access
#   - The age private key available somewhere (paper, backpack USB, Vaultwarden)
#   - Internet connectivity
#   - This script run from the raccoonnest-bootstrap/ directory on the recovery USB
#
# Usage:
#   sudo ./bootstrap.sh
#
# Note: this is idempotent by design — if it fails partway through, you can
# re-run after fixing whatever broke and it'll pick up.

set -euo pipefail

# --- Helpers ---

COLOR_RED='\033[0;31m'
COLOR_GREEN='\033[0;32m'
COLOR_YELLOW='\033[0;33m'
COLOR_BLUE='\033[0;34m'
COLOR_RESET='\033[0m'

log()   { echo -e "${COLOR_BLUE}[$(date '+%H:%M:%S')]${COLOR_RESET} $*"; }
ok()    { echo -e "${COLOR_GREEN}✓${COLOR_RESET} $*"; }
warn()  { echo -e "${COLOR_YELLOW}⚠${COLOR_RESET} $*"; }
fail()  { echo -e "${COLOR_RED}✗${COLOR_RESET} $*" >&2; exit 1; }

# --- Banner ---

if [ -f ./ascii/raccoon.txt ]; then
    cat ./ascii/raccoon.txt
fi
echo
echo "=============================================="
echo "         RaccoonNest Bootstrap Dispatcher"
echo "=============================================="
echo

# --- Pre-flight ---

if [ "$EUID" -ne 0 ]; then
    fail "Must be run as root (use sudo)"
fi

for cmd in age jq curl tar; do
    if ! command -v "$cmd" > /dev/null 2>&1; then
        log "Installing $cmd..."
        apt-get install -y "$cmd" > /dev/null 2>&1 || fail "Could not install $cmd"
    fi
done

# --- Hardware hint ---

PRODUCT="unknown"
if [ -f /sys/class/dmi/id/product_name ]; then
    PRODUCT=$(cat /sys/class/dmi/id/product_name | tr -d '\0')
    log "Detected hardware: $PRODUCT"
fi

# --- Box selection ---

echo
echo "Which box is this?"
echo "  1) main     — raccoonnest-main  (small mini PC, infrastructure)"
echo "  2) ai-1     — raccoonnest-ai-1  (GPU desktop)"
echo "  3) ai-2     — raccoonnest-ai-2  (additional AI box)"
echo "  4) ai-N     — raccoonnest-ai-N  (enter N manually)"
echo "  5) agent    — raccoonnest-agent (dedicated OpenClaw isolation box)"
echo

read -rp "Choice [1-5]: " BOX_CHOICE

case "$BOX_CHOICE" in
    1) BOX="main" ;;
    2) BOX="ai-1" ;;
    3) BOX="ai-2" ;;
    4)
        read -rp "Enter AI box number (integer): " N
        BOX="ai-$N"
        ;;
    5) BOX="agent" ;;
    *) fail "Invalid choice" ;;
esac

log "Provisioning as: $BOX"

# --- Age private key ---

echo
echo "Location of age private key (AGE-SECRET-KEY-1...):"
echo "  Options:"
echo "    - Already on disk at /tmp/age-key.txt (press enter)"
echo "    - Copy from Vaultwarden, paste here"
echo "    - Mount backpack VeraCrypt USB, point here"
echo

read -rp "Path to age-key.txt [/tmp/age-key.txt]: " AGE_KEY_PATH
AGE_KEY_PATH="${AGE_KEY_PATH:-/tmp/age-key.txt}"

if [ ! -f "$AGE_KEY_PATH" ]; then
    echo
    echo "No file at $AGE_KEY_PATH."
    echo "Paste the full AGE-SECRET-KEY-1... string (one line), then Enter, then Ctrl+D:"
    cat > "$AGE_KEY_PATH"
    chmod 600 "$AGE_KEY_PATH"
fi

if ! head -1 "$AGE_KEY_PATH" | grep -q "^AGE-SECRET-KEY-1"; then
    fail "File at $AGE_KEY_PATH doesn't look like an age private key"
fi

ok "age key loaded"

# --- Decrypt config + secrets ---

log "Decrypting raccoonnest-config.json.age..."
if [ ! -f raccoonnest-config.json.age ]; then
    fail "raccoonnest-config.json.age not found in current directory"
fi
age -d -i "$AGE_KEY_PATH" -o /tmp/raccoonnest-config.json raccoonnest-config.json.age || \
    fail "Could not decrypt config — wrong age key?"
chmod 600 /tmp/raccoonnest-config.json
ok "config decrypted to /tmp/raccoonnest-config.json"

log "Decrypting secrets.env.age..."
if [ ! -f secrets.env.age ]; then
    fail "secrets.env.age not found in current directory"
fi
age -d -i "$AGE_KEY_PATH" -o /tmp/secrets.env secrets.env.age || \
    fail "Could not decrypt secrets"
chmod 600 /tmp/secrets.env
ok "secrets decrypted to /tmp/secrets.env"

# Sanity check: config is valid JSON
if ! jq empty /tmp/raccoonnest-config.json > /dev/null 2>&1; then
    fail "Decrypted config is not valid JSON"
fi
ok "config validated"

# Sanity check: secrets has required vars
source /tmp/secrets.env
for var in B2_ACCOUNT_ID B2_ACCOUNT_KEY RESTIC_PASSWORD TAILSCALE_AUTH_KEY; do
    if [ -z "${!var:-}" ]; then
        fail "secrets.env missing required var: $var"
    fi
done
ok "secrets validated (at minimum B2, restic, tailscale present)"

# --- Extract repo snapshot ---

if [ -f raccoonnest-snapshot.tar.gz ]; then
    log "Extracting repo snapshot to /tmp/raccoonnest-repo..."
    rm -rf /tmp/raccoonnest-repo
    mkdir -p /tmp/raccoonnest-repo
    tar -xzf raccoonnest-snapshot.tar.gz -C /tmp/raccoonnest-repo
    ok "repo snapshot at /tmp/raccoonnest-repo"
else
    warn "No raccoonnest-snapshot.tar.gz — skipping repo extraction"
    warn "Bootstrap will clone from GitHub instead"
fi

# --- Dispatch ---

echo
log "Dispatching to bootstrap-${BOX%%-*}.sh..."
echo

# Note: scripts take args: $1 = box name, $2 = config path, $3 = secrets path
case "$BOX" in
    main)
        if [ ! -f ./bootstrap-main.sh ]; then fail "bootstrap-main.sh not found"; fi
        bash ./bootstrap-main.sh /tmp/raccoonnest-config.json /tmp/secrets.env
        ;;
    ai-*)
        if [ ! -f ./bootstrap-ai.sh ]; then fail "bootstrap-ai.sh not found"; fi
        bash ./bootstrap-ai.sh "$BOX" /tmp/raccoonnest-config.json /tmp/secrets.env
        ;;
    agent)
        if [ ! -f ./bootstrap-agent.sh ]; then
            warn "bootstrap-agent.sh not written yet — deploy OpenClaw sandbox on main instead"
            fail "bootstrap-agent.sh not found"
        fi
        bash ./bootstrap-agent.sh /tmp/raccoonnest-config.json /tmp/secrets.env
        ;;
esac

# --- Cleanup ---

log "Cleaning up decrypted files from /tmp..."
shred -uvz /tmp/secrets.env 2>/dev/null || rm -f /tmp/secrets.env
# Config isn't secret once deployed, but still good hygiene
shred -uvz /tmp/raccoonnest-config.json 2>/dev/null || rm -f /tmp/raccoonnest-config.json
ok "cleaned up"

echo
echo "=============================================="
echo "         Bootstrap complete for: $BOX"
echo "=============================================="
echo
ok "Reboot recommended: sudo reboot"
ok "Then verify with: plan/60-runbooks/recovery-usb-use.md verification section"
echo
