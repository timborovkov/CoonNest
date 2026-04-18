#!/bin/bash
#
# bootstrap-ai.sh — provision a fresh raccoonnest-ai-N box.
#
# Called by bootstrap.sh. Receives:
#   $1 = box suffix (e.g., "ai-1", "ai-2")
#   $2 = path to decrypted raccoonnest-config.json
#   $3 = path to decrypted secrets.env
#
# Works for any AI box number. Just make sure the box has an entry in
# raccoonnest-config.json under `boxes` with hostname "raccoonnest-$1".
#
# What this does:
#   1. Set hostname (raccoonnest-ai-N)
#   2. apt upgrade + install base packages
#   3. Harden SSH
#   4. UFW + fail2ban
#   5. NVIDIA drivers (autoinstall)
#   6. NVIDIA Container Toolkit
#   7. Install Tailscale
#   8. Install Docker
#   9. LUKS-format + mount data drive
#   10. Install Ollama (bare-metal)
#   11. Accept raccoonnest-main's SSH key for rsync
#
# Idempotent. AI boxes don't restore from B2 directly — their data is
# mirrored to raccoonnest-main and backed up from there; on fresh AI box,
# rsync from raccoonnest-main's ai-mirror/ repopulates.

set -euo pipefail

BOX_SUFFIX="$1"   # e.g., "ai-1"
CONFIG="$2"
SECRETS="$3"

source "$SECRETS"

# --- Helpers ---

log()  { echo -e "\033[0;34m[$(date '+%H:%M:%S')]\033[0m $*"; }
ok()   { echo -e "\033[0;32m✓\033[0m $*"; }
warn() { echo -e "\033[0;33m⚠\033[0m $*"; }
fail() { echo -e "\033[0;31m✗\033[0m $*" >&2; exit 1; }

HOSTNAME="raccoonnest-$BOX_SUFFIX"
LINUX_USER=$(jq -r '.owner.linux_user' "$CONFIG")

[ -z "$LINUX_USER" ] && fail "linux_user not in config"

log "Provisioning: hostname=$HOSTNAME user=$LINUX_USER"

# --- 1. Hostname ---

log "[1/11] Setting hostname..."
hostnamectl set-hostname "$HOSTNAME"
sed -i "/127.0.1.1/d" /etc/hosts
echo "127.0.1.1 $HOSTNAME" >> /etc/hosts
ok "hostname = $HOSTNAME"

# --- 2. Base packages ---

log "[2/11] apt update + base packages..."
apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get upgrade -yq > /dev/null
DEBIAN_FRONTEND=noninteractive apt-get install -yq \
    curl git vim ufw fail2ban unattended-upgrades \
    htop ncdu rsync age jq figlet \
    cryptsetup landscape-common > /dev/null
ok "base packages installed"

# --- 3. SSH hardening ---

log "[3/11] SSH hardening..."
cat > /etc/ssh/sshd_config.d/raccoonnest.conf <<EOF
PermitRootLogin no
PasswordAuthentication no
PubkeyAuthentication yes
UsePAM yes
AllowUsers $LINUX_USER
X11Forwarding no
EOF
systemctl reload sshd
ok "SSH hardened"

# --- 4. UFW + fail2ban ---

log "[4/11] UFW + fail2ban..."
ufw --force reset > /dev/null
ufw default deny incoming > /dev/null
ufw default allow outgoing > /dev/null
ufw allow ssh > /dev/null
ufw --force enable > /dev/null
systemctl enable --now fail2ban > /dev/null 2>&1
ok "UFW + fail2ban active"

# --- 5. NVIDIA drivers ---

log "[5/11] NVIDIA drivers (this can take a few minutes)..."
if ! command -v nvidia-smi > /dev/null 2>&1; then
    DEBIAN_FRONTEND=noninteractive ubuntu-drivers autoinstall || \
        warn "NVIDIA autoinstall had issues — may need manual attention after reboot"
    warn "REBOOT REQUIRED after bootstrap completes for NVIDIA drivers to activate"
else
    ok "NVIDIA driver already present"
    nvidia-smi --query-gpu=name,driver_version --format=csv,noheader | head -1
fi

# --- 6. NVIDIA Container Toolkit ---

log "[6/11] NVIDIA Container Toolkit..."
if ! command -v nvidia-ctk > /dev/null 2>&1; then
    distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
    curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey 2>/dev/null | \
        gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
    curl -s -L https://nvidia.github.io/libnvidia-container/$distribution/libnvidia-container.list | \
        sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' \
        > /etc/apt/sources.list.d/nvidia-container-toolkit.list
    apt-get update -qq
    DEBIAN_FRONTEND=noninteractive apt-get install -yq nvidia-container-toolkit > /dev/null
fi
ok "NVIDIA Container Toolkit installed"

# --- 7. Tailscale ---

log "[7/11] Tailscale..."
if ! command -v tailscale > /dev/null; then
    curl -fsSL https://tailscale.com/install.sh | sh > /dev/null 2>&1
fi
if ! tailscale status > /dev/null 2>&1; then
    tailscale up --ssh --auth-key="$TAILSCALE_AUTH_KEY" --hostname="$HOSTNAME" --accept-routes > /dev/null
fi
ufw allow in on tailscale0 > /dev/null
ok "Tailscale joined"

# --- 8. Docker + nvidia runtime ---

log "[8/11] Docker..."
if ! command -v docker > /dev/null; then
    curl -fsSL https://get.docker.com | sh > /dev/null 2>&1
fi
usermod -aG docker "$LINUX_USER"

# Configure NVIDIA runtime for Docker
nvidia-ctk runtime configure --runtime=docker > /dev/null 2>&1 || \
    warn "nvidia-ctk configure failed — run manually after reboot"
systemctl restart docker

ok "Docker + NVIDIA runtime configured"

# --- 9. LUKS data drive ---

log "[9/11] LUKS data drive..."

# Detect data disk (typically nvme1n1 for secondary NVMe, or sda for SATA)
OS_DISK=$(lsblk -no NAME,MOUNTPOINTS -P | grep '"MOUNTPOINTS":"/"' | sed 's/NAME="//;s/".*//' | sed 's/[0-9]*$//' | sed 's/p$//' | head -1)

DATA_DISK=""
for candidate in nvme1n1 sda sdb; do
    if [ -b "/dev/$candidate" ] && [ "/dev/$candidate" != "/dev/$OS_DISK" ]; then
        if ! mount | grep -q " /mnt/data "; then
            DATA_DISK="/dev/$candidate"
            break
        fi
    fi
done

if mount | grep -q " /mnt/data "; then
    ok "/mnt/data already mounted"
elif [ -z "$DATA_DISK" ]; then
    warn "No data disk found — set up manually per full-setup-ai.md"
else
    log "    formatting $DATA_DISK with LUKS (DESTRUCTIVE)..."
    read -rp "Confirm: wipe $DATA_DISK and LUKS-format? [yes/NO]: " CONFIRM
    if [ "$CONFIRM" = "yes" ]; then
        echo -n "$LUKS_DATA_PASSPHRASE" | cryptsetup luksFormat "$DATA_DISK" --key-file=-
        echo -n "$LUKS_DATA_PASSPHRASE" | cryptsetup luksOpen "$DATA_DISK" data --key-file=-
        mkfs.ext4 -L raccoonnest-ai-data /dev/mapper/data > /dev/null
        mkdir -p /mnt/data
        mount /dev/mapper/data /mnt/data

        dd if=/dev/urandom of=/root/data.key bs=1024 count=4 status=none
        chmod 600 /root/data.key
        echo -n "$LUKS_DATA_PASSPHRASE" | cryptsetup luksAddKey "$DATA_DISK" /root/data.key --key-file=-

        DATA_UUID=$(blkid -s UUID -o value "$DATA_DISK")
        echo "data UUID=$DATA_UUID /root/data.key luks" >> /etc/crypttab
        echo "/dev/mapper/data /mnt/data ext4 defaults,nofail 0 2" >> /etc/fstab

        update-initramfs -u > /dev/null 2>&1
        ok "data drive LUKS-encrypted and mounted at /mnt/data"
    fi
fi

mkdir -p /mnt/data/{notebooks,lora-outputs,training-data,models,comfyui,whisper-cache,kokoro-cache,open-webui}
chown -R "$LINUX_USER:$LINUX_USER" /mnt/data
ok "AI service directories created under /mnt/data"

# --- 10. Ollama ---

log "[10/11] Ollama (bare-metal install)..."
if ! command -v ollama > /dev/null 2>&1; then
    curl -fsSL https://ollama.com/install.sh | sh > /dev/null 2>&1
fi

# Configure to listen on tailnet and store models on data drive
mkdir -p /etc/systemd/system/ollama.service.d
cat > /etc/systemd/system/ollama.service.d/override.conf <<EOF
[Service]
Environment="OLLAMA_HOST=0.0.0.0:11434"
Environment="OLLAMA_MODELS=/mnt/data/models"
EOF
systemctl daemon-reload
systemctl restart ollama

# UFW rule for tailnet-only access to Ollama port
ufw allow in on tailscale0 to any port 11434 > /dev/null
ok "Ollama configured (listen 0.0.0.0:11434, models at /mnt/data/models)"

# --- 11. Accept raccoonnest-main's key for rsync ---

log "[11/11] Authorizing raccoonnest-main for rsync..."
if [ -n "${RACCOONNEST_MAIN_PUBKEY:-}" ]; then
    AUTH_KEYS="/home/$LINUX_USER/.ssh/authorized_keys"
    mkdir -p "/home/$LINUX_USER/.ssh"
    chmod 700 "/home/$LINUX_USER/.ssh"
    if ! grep -qF "$RACCOONNEST_MAIN_PUBKEY" "$AUTH_KEYS" 2>/dev/null; then
        echo "$RACCOONNEST_MAIN_PUBKEY" >> "$AUTH_KEYS"
    fi
    chmod 600 "$AUTH_KEYS"
    chown -R "$LINUX_USER:$LINUX_USER" "/home/$LINUX_USER/.ssh"
    ok "raccoonnest-main SSH key authorized for rsync"
else
    warn "RACCOONNEST_MAIN_PUBKEY not in secrets.env — add manually before backup runs"
fi

# --- Done ---

echo
ok "bootstrap-ai.sh completed for $HOSTNAME"
echo
echo "Next manual steps:"
echo "  1. Reboot (required for NVIDIA drivers): sudo reboot"
echo "  2. After reboot, verify: nvidia-smi && docker run --rm --gpus all nvidia/cuda:12.4.0-base-ubuntu22.04 nvidia-smi"
echo "  3. In Coolify UI on raccoonnest-main: Servers → Add Server: $HOSTNAME"
echo "     (see runbook: add-coolify-server.md)"
echo "  4. Deploy AI services via Coolify targeting this box"
echo "     (see runbook: ai-services-setup.md)"
echo "  5. From raccoonnest-main: verify rsync works:"
echo "       sudo ssh $LINUX_USER@$HOSTNAME hostname"
echo "  6. Pull starter Ollama models:"
echo "       ollama pull llama3.2:3b qwen2.5:7b qwen2.5:14b"
echo "  7. Update CHANGELOG, commit, push"
echo
