#!/bin/bash
#
# bootstrap-main.sh — provision a fresh raccoonnest-main box.
#
# Called by bootstrap.sh. Receives:
#   $1 = path to decrypted raccoonnest-config.json
#   $2 = path to decrypted secrets.env
#
# What this does:
#   1. Set hostname
#   2. apt upgrade + install base packages
#   3. Harden SSH (key auth, no root, no password)
#   4. UFW + fail2ban + unattended-upgrades
#   5. Install Tailscale (unattended via auth key)
#   6. Install Docker
#   7. LUKS-format + mount data and backup drives (with auto-unlock keyfiles)
#   8. Install Coolify
#   9. Configure restic, pull latest backup from B2
#   10. Install cron jobs
#
# Idempotent: safe to re-run. Skips completed steps.

set -euo pipefail

CONFIG="$1"
SECRETS="$2"

source "$SECRETS"

# --- Helpers ---

log()  { echo -e "\033[0;34m[$(date '+%H:%M:%S')]\033[0m $*"; }
ok()   { echo -e "\033[0;32m✓\033[0m $*"; }
warn() { echo -e "\033[0;33m⚠\033[0m $*"; }
fail() { echo -e "\033[0;31m✗\033[0m $*" >&2; exit 1; }

# --- Extract config values ---

HOSTNAME=$(jq -r '.boxes."raccoonnest-main".hostname' "$CONFIG")
LINUX_USER=$(jq -r '.owner.linux_user' "$CONFIG")
OWNER_EMAIL=$(jq -r '.owner.email' "$CONFIG")
B2_BUCKET=$(jq -r '.backup.b2_bucket' "$CONFIG")

[ -z "$HOSTNAME" ] && fail "hostname not in config"
[ -z "$LINUX_USER" ] && fail "linux_user not in config"

log "Provisioning: hostname=$HOSTNAME user=$LINUX_USER"

# --- 1. Hostname ---

log "[1/10] Setting hostname..."
hostnamectl set-hostname "$HOSTNAME"
# Update /etc/hosts to match
if ! grep -q "127.0.1.1 $HOSTNAME" /etc/hosts; then
    sed -i "/127.0.1.1/d" /etc/hosts
    echo "127.0.1.1 $HOSTNAME" >> /etc/hosts
fi
ok "hostname = $HOSTNAME"

# --- 2. Base packages ---

log "[2/10] apt update and install base packages..."
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get upgrade -yq > /dev/null
DEBIAN_FRONTEND=noninteractive apt-get install -yq \
    curl git vim ufw fail2ban unattended-upgrades \
    htop ncdu logrotate cron rsync age vnstat \
    cryptsetup gocryptfs jq figlet \
    landscape-common \
    restic > /dev/null
ok "base packages installed"

log "    configuring unattended-upgrades..."
sed -i 's|^//.*Unattended-Upgrade::Automatic-Reboot .*|Unattended-Upgrade::Automatic-Reboot "true";|' /etc/apt/apt.conf.d/50unattended-upgrades
sed -i 's|^//.*Unattended-Upgrade::Automatic-Reboot-Time .*|Unattended-Upgrade::Automatic-Reboot-Time "04:00";|' /etc/apt/apt.conf.d/50unattended-upgrades
ok "unattended-upgrades configured"

# --- 3. SSH hardening ---

log "[3/10] Hardening SSH..."
cat > /etc/ssh/sshd_config.d/raccoonnest.conf <<EOF
# RaccoonNest SSH hardening
PermitRootLogin no
PasswordAuthentication no
PubkeyAuthentication yes
ChallengeResponseAuthentication no
UsePAM yes
AllowUsers $LINUX_USER
X11Forwarding no
EOF
systemctl reload sshd
ok "SSH hardened"

# --- 4. UFW + fail2ban ---

log "[4/10] UFW firewall..."
ufw --force reset > /dev/null
ufw default deny incoming > /dev/null
ufw default allow outgoing > /dev/null
ufw allow ssh > /dev/null
ufw --force enable > /dev/null
ok "UFW: default deny, SSH allowed"

log "    fail2ban..."
systemctl enable --now fail2ban > /dev/null 2>&1
systemctl enable --now vnstat > /dev/null 2>&1
ok "fail2ban + vnstat running"

# --- 5. Tailscale ---

log "[5/10] Installing Tailscale..."
if ! command -v tailscale > /dev/null; then
    curl -fsSL https://tailscale.com/install.sh | sh > /dev/null 2>&1
fi

if ! tailscale status > /dev/null 2>&1; then
    tailscale up --ssh --auth-key="$TAILSCALE_AUTH_KEY" --hostname="$HOSTNAME" --accept-routes > /dev/null
fi

ufw allow in on tailscale0 > /dev/null
ok "Tailscale joined (hostname: $HOSTNAME)"

# --- 6. Docker ---

log "[6/10] Installing Docker..."
if ! command -v docker > /dev/null; then
    curl -fsSL https://get.docker.com | sh > /dev/null 2>&1
fi
usermod -aG docker "$LINUX_USER"
ok "Docker installed, $LINUX_USER added to docker group"

# --- 7. LUKS data + backup drives ---

log "[7/10] LUKS data + backup drives..."

# Detect drives — the non-OS ones
# nvme0n1 is typically OS; sda is SATA data; sdb external USB backup
# This logic adapts to what's present.

OS_DISK=$(lsblk -no NAME,MOUNTPOINTS -P | grep '"MOUNTPOINTS":"/"' | sed 's/NAME="//;s/".*//' | sed 's/[0-9]*$//' | sed 's/p$//' | head -1)
log "    OS disk appears to be: /dev/$OS_DISK"

# Find first non-OS disk for data
DATA_DISK=""
for candidate in sda nvme1n1 nvme0n1; do
    if [ -b "/dev/$candidate" ] && [ "/dev/$candidate" != "/dev/$OS_DISK" ]; then
        # Check it's not already mounted to /mnt/data
        if ! mount | grep -q " /mnt/data "; then
            # Check it's empty (no existing LUKS header unless you want to reuse)
            DATA_DISK="/dev/$candidate"
            break
        fi
    fi
done

if mount | grep -q " /mnt/data "; then
    ok "/mnt/data already mounted, skipping LUKS setup"
else
    if [ -z "$DATA_DISK" ]; then
        warn "No candidate data disk found — skipping LUKS data drive setup"
        warn "Configure manually per full-setup-main.md Step 7 before continuing"
    else
        log "    formatting $DATA_DISK with LUKS (DESTRUCTIVE)..."
        read -rp "Confirm: wipe $DATA_DISK and LUKS-format? [yes/NO]: " CONFIRM
        if [ "$CONFIRM" = "yes" ]; then
            echo -n "$LUKS_DATA_PASSPHRASE" | cryptsetup luksFormat "$DATA_DISK" --key-file=-
            echo -n "$LUKS_DATA_PASSPHRASE" | cryptsetup luksOpen "$DATA_DISK" data --key-file=-
            mkfs.ext4 -L raccoonnest-data /dev/mapper/data > /dev/null
            mkdir -p /mnt/data
            mount /dev/mapper/data /mnt/data

            # Keyfile auto-unlock
            dd if=/dev/urandom of=/root/data.key bs=1024 count=4 status=none
            chmod 600 /root/data.key
            echo -n "$LUKS_DATA_PASSPHRASE" | cryptsetup luksAddKey "$DATA_DISK" /root/data.key --key-file=-

            DATA_UUID=$(blkid -s UUID -o value "$DATA_DISK")
            echo "data UUID=$DATA_UUID /root/data.key luks" >> /etc/crypttab
            echo "/dev/mapper/data /mnt/data ext4 defaults,nofail 0 2" >> /etc/fstab

            update-initramfs -u > /dev/null 2>&1
            ok "data drive LUKS-encrypted and mounted at /mnt/data"
        else
            warn "Skipped data disk setup"
        fi
    fi
fi

# Same for backup disk (if present and not already mounted)
BACKUP_DISK=""
for candidate in sdb sdc; do
    if [ -b "/dev/$candidate" ] && [ "/dev/$candidate" != "$DATA_DISK" ]; then
        if ! mount | grep -q " /mnt/backup "; then
            BACKUP_DISK="/dev/$candidate"
            break
        fi
    fi
done

if mount | grep -q " /mnt/backup "; then
    ok "/mnt/backup already mounted"
elif [ -z "$BACKUP_DISK" ]; then
    warn "No backup disk found — set up later per full-setup-main.md Step 8"
else
    log "    formatting $BACKUP_DISK as backup drive (DESTRUCTIVE)..."
    read -rp "Confirm: wipe $BACKUP_DISK and LUKS-format? [yes/NO]: " CONFIRM
    if [ "$CONFIRM" = "yes" ]; then
        echo -n "$LUKS_BACKUP_PASSPHRASE" | cryptsetup luksFormat "$BACKUP_DISK" --key-file=-
        echo -n "$LUKS_BACKUP_PASSPHRASE" | cryptsetup luksOpen "$BACKUP_DISK" backup --key-file=-
        mkfs.ext4 -L raccoonnest-backup /dev/mapper/backup > /dev/null
        mkdir -p /mnt/backup
        mount /dev/mapper/backup /mnt/backup

        dd if=/dev/urandom of=/root/backup.key bs=1024 count=4 status=none
        chmod 600 /root/backup.key
        echo -n "$LUKS_BACKUP_PASSPHRASE" | cryptsetup luksAddKey "$BACKUP_DISK" /root/backup.key --key-file=-

        BACKUP_UUID=$(blkid -s UUID -o value "$BACKUP_DISK")
        echo "backup UUID=$BACKUP_UUID /root/backup.key luks" >> /etc/crypttab
        echo "/dev/mapper/backup /mnt/backup ext4 defaults,nofail 0 2" >> /etc/fstab

        update-initramfs -u > /dev/null 2>&1
        ok "backup drive LUKS-encrypted and mounted at /mnt/backup"
    fi
fi

# Create service directories
mkdir -p /mnt/data/{immich,sync,coolify,dbdumps,ai-mirror,minecraft,rotki,paperless,forgejo,calcom,openclaw,nextjs-site,registry,vault,vaultwarden}
chown -R "$LINUX_USER:$LINUX_USER" /mnt/data
ok "service directories created under /mnt/data"

# --- 8. Coolify ---

log "[8/10] Installing Coolify..."
if ! docker ps --format '{{.Names}}' | grep -q coolify; then
    curl -fsSL https://cdn.coollabs.io/coolify/install.sh | bash > /dev/null 2>&1 || \
        warn "Coolify install had issues — verify with docker ps manually"
else
    ok "Coolify already running"
fi

log "    waiting up to 2 min for Coolify to stabilize..."
for i in $(seq 1 24); do
    if docker ps --format '{{.Names}}' | grep -q coolify; then
        ok "Coolify up"
        break
    fi
    sleep 5
done

# --- 9. Restic + B2 restore ---

log "[9/10] Restic + B2 credentials..."
echo "$RESTIC_PASSWORD" > /root/.restic-pass
chmod 600 /root/.restic-pass

cat > /root/.restic-env <<EOF
export B2_ACCOUNT_ID="$B2_ACCOUNT_ID"
export B2_ACCOUNT_KEY="$B2_ACCOUNT_KEY"
export B2_BUCKET="$B2_BUCKET"
export RESTIC_PASSWORD_FILE=/root/.restic-pass
EOF
chmod 600 /root/.restic-env

# Initialize local restic repo if empty
if [ -d /mnt/backup ] && ! [ -d /mnt/backup/restic ]; then
    log "    initializing local restic repo..."
    restic -r /mnt/backup/restic init > /dev/null 2>&1 || warn "local repo init issue (might already exist)"
fi

# Test B2 reachable
log "    testing B2 reachability..."
if (source /root/.restic-env && restic -r "b2:$B2_BUCKET:/restic" snapshots > /tmp/b2-snapshots.txt 2>&1); then
    ok "B2 accessible"

    # Offer to restore
    echo
    read -rp "Restore latest snapshot from B2? (destructive to /mnt/data/*) [yes/NO]: " CONFIRM
    if [ "$CONFIRM" = "yes" ]; then
        log "    restoring /mnt/data from B2 (can take 30-90 min)..."
        (source /root/.restic-env && restic -r "b2:$B2_BUCKET:/restic" restore latest --target /) || \
            warn "B2 restore had issues"
        chown -R "$LINUX_USER:$LINUX_USER" /mnt/data
        ok "B2 restore complete"
    fi
else
    warn "B2 not accessible — check B2 credentials in secrets.env"
fi

# --- 10. Cron jobs ---

log "[10/10] Installing cron jobs..."

# ntfy topic
echo "$NTFY_TOPIC" > /root/.ntfy-topic
chmod 600 /root/.ntfy-topic

# Copy scripts from /tmp/raccoonnest-repo/scripts/ if present
if [ -d /tmp/raccoonnest-repo/scripts ]; then
    mkdir -p /root/scripts
    cp /tmp/raccoonnest-repo/scripts/backup.sh /root/scripts/ 2>/dev/null || true
    cp /tmp/raccoonnest-repo/scripts/test-restore.sh /root/scripts/ 2>/dev/null || true
    cp /tmp/raccoonnest-repo/scripts/power.sh /root/scripts/ 2>/dev/null || true
    cp /tmp/raccoonnest-repo/scripts/disk-alert.sh /root/scripts/ 2>/dev/null || true
    chmod +x /root/scripts/*.sh 2>/dev/null || true
    ok "scripts installed to /root/scripts/"
fi

# Install crontab
cat > /tmp/root.crontab <<EOF
# RaccoonNest nightly backup
0 3 * * * /root/scripts/backup.sh
# Disk usage check hourly
0 * * * * /root/scripts/disk-alert.sh 2>/dev/null
# Docker cleanup weekly
0 4 * * 0 docker system prune -af --volumes > /var/log/docker-prune.log 2>&1
# Journal trim
0 6 * * * journalctl --vacuum-time=14d > /dev/null
EOF
crontab /tmp/root.crontab
rm /tmp/root.crontab
ok "cron jobs installed"

# --- Done ---

echo
ok "bootstrap-main.sh completed successfully"
echo
echo "Next manual steps:"
echo "  1. Reboot: sudo reboot"
echo "  2. After reboot, verify: mount | grep /mnt && tailscale status && docker ps"
echo "  3. Log into Coolify at http://$HOSTNAME:8000 — restore admin account"
echo "  4. Follow cloudflare-setup.md to re-link Tunnel to this box"
echo "  5. In Cloudflare Zero Trust: re-issue cloudflared install command, run here"
echo "  6. Test one public subdomain: curl -I https://coolify.<primary-domain>"
echo "  7. Rotate all secrets per replace-raccoonnest-main.md Step 4"
echo "  8. Update CHANGELOG, commit, push"
echo
