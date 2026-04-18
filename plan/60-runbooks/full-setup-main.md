# Runbook: Full Setup of `raccoonnest-main`

**Last updated:** 2026-04-18
**Applies to:** fresh hardware, bare metal to operational `raccoonnest-main`
**Estimated time:** 2-3 hours
**Prerequisites:** Hardware assembled (Phase 2 complete), Ubuntu installer USB ready, empty data SSD installed, monitor + keyboard attached for first hour

## Overview

This runbook takes a fresh mini PC and brings it to the state where Coolify is installed, backups are running, and you can deploy services. Does not cover Cloudflare setup (separate runbook) or service deployment (covered per-service).

## Step 1: Ubuntu install

1. Plug in monitor, keyboard, ethernet, power. USB installer in a USB port.
2. Power on. Mash F12 (Lenovo), F10 (HP), or F12 (Dell) at boot to get boot menu.
3. Select USB → UEFI boot.
4. Ubuntu Server 24.04 LTS installer wizard:
   - Language: English
   - Keyboard: your layout
   - Network: should auto-detect ethernet via DHCP. Verify IP matches router's DHCP reservation.
   - Proxy: skip
   - Mirror: default (Ubuntu archive)
   - **Storage layout:** "Custom storage layout"
     - On the NVMe (e.g. `nvme0n1`): create Ubuntu root partition (ext4, ~all of NVMe, mount `/`). Can skip separate `/boot` partition for simplicity; modern Ubuntu handles single-partition fine.
     - On the SATA SSD (e.g. `sda`): **do not format here.** We'll LUKS-encrypt it manually post-install.
     - Swap: 2-4 GB swapfile (Ubuntu default) or a small swap partition; either is fine.
   - Profile: Name `Tim Borovkov`, username `tim`, hostname `raccoonnest-main`, password strong (record in Vaultwarden once it exists; until then, on paper in your wallet)
   - **SSH setup:** Install OpenSSH server: YES. "Import SSH identity from GitHub": if you want, put your GitHub username `timborovkov` here so your SSH keys autopopulate. Or skip and ssh-copy-id later.
   - **Featured server snaps:** skip all
5. Wait for install. Reboot when prompted, **remove USB during reboot**.
6. First boot: log in as `tim` at the console. Check IP with `ip addr`. Should match DHCP reservation.
7. From laptop: `ssh tim@192.168.1.50`. If you imported GitHub keys, this works immediately. Otherwise use password for now.

## Step 2: Base system hardening

```bash
# Full update
sudo apt update && sudo apt upgrade -y

# Essential tools
sudo apt install -y \
    curl git vim ufw fail2ban unattended-upgrades \
    htop ncdu logrotate cron rsync age vnstat \
    cryptsetup gocryptfs jq figlet \
    landscape-common  # for the fancy motd sysinfo
```

**Auto security updates with reboot:**
```bash
sudo dpkg-reconfigure -plow unattended-upgrades
sudo vim /etc/apt/apt.conf.d/50unattended-upgrades
```

Find and set:
```
Unattended-Upgrade::Automatic-Reboot "true";
Unattended-Upgrade::Automatic-Reboot-Time "04:00";
```

## Step 3: SSH key auth

If you imported GitHub keys during install, skip the copy step.

From your laptop:
```bash
# If you don't have a key:
ssh-keygen -t ed25519 -C "tim@laptop"

# Copy to server:
ssh-copy-id tim@192.168.1.50
```

On `raccoonnest-main`, lock down SSH:
```bash
sudo vim /etc/ssh/sshd_config
```

Set:
```
PermitRootLogin no
PasswordAuthentication no
PubkeyAuthentication yes
```

```bash
sudo systemctl restart sshd
```

⚠️ **Before closing your existing SSH session, open a NEW terminal and verify key login works:**
```bash
ssh tim@192.168.1.50
```
If it works, close both and move on. If not, troubleshoot from the existing session.

## Step 4: Firewall

```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow ssh
sudo ufw enable
# Answer "y" when warned about disrupting SSH (you're on key auth, UFW allows SSH)

sudo systemctl enable --now fail2ban
sudo fail2ban-client status sshd  # should be active

sudo systemctl enable --now vnstat
```

## Step 5: Tailscale

```bash
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up --ssh
```

Click the URL it prints. Log in with your Google/GitHub account (stick with one — this is your tailnet identity forever).

In Tailscale admin console (`login.tailscale.com`):
- **Settings → General → MagicDNS:** enable
- **Settings → General → HTTPS certificates:** enable (needed for `*.raccoonnest-main.<tailnet>.ts.net` to get real TLS)
- **Machines → raccoonnest-main:** verify it shows up as online

Allow Tailscale through firewall:
```bash
sudo ufw allow in on tailscale0
```

Install Tailscale on your laptop and phone. Log into the same account.

**Verify from phone on cellular** (turn off Wi-Fi):
```
ping raccoonnest-main
ssh tim@raccoonnest-main  # should work via Tailscale SSH
```

## Step 6: Docker

```bash
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER
# Log out and back in for group to take effect
exit
```

Reconnect:
```bash
ssh tim@raccoonnest-main
docker run --rm hello-world
```

Should print the "Hello from Docker!" message.

## Step 7: LUKS-encrypt and mount data drive

⚠️ **This WIPES the data drive.** Make sure you've identified the right drive.

```bash
lsblk
# Output should show:
# nvme0n1  (OS drive, has partitions)
# sda      (empty data drive — the SATA SSD you installed)
```

**Format:**
```bash
sudo cryptsetup luksFormat /dev/sda
# Type YES to confirm
# Set a strong passphrase. Record in Vaultwarden (later) and paper.
# For now, write this down — you'll need it for the keyfile step below.

sudo cryptsetup luksOpen /dev/sda data
# Enter the passphrase

sudo mkfs.ext4 /dev/mapper/data

sudo mkdir -p /mnt/data
sudo mount /dev/mapper/data /mnt/data
```

**Auto-unlock keyfile (so reboots work without typing passphrase):**
```bash
sudo dd if=/dev/urandom of=/root/data.key bs=1024 count=4
sudo chmod 600 /root/data.key

sudo cryptsetup luksAddKey /dev/sda /root/data.key
# Enter the original passphrase when prompted

# Now add to crypttab and fstab for auto-mount
DATA_UUID=$(sudo blkid -s UUID -o value /dev/sda)
echo "data UUID=$DATA_UUID /root/data.key luks" | sudo tee -a /etc/crypttab
echo "/dev/mapper/data /mnt/data ext4 defaults,nofail 0 2" | sudo tee -a /etc/fstab

# Test that crypttab works by regenerating initramfs
sudo update-initramfs -u
```

**Verify:** `sudo reboot`. After reboot, SSH back in and check `/mnt/data` is mounted:
```bash
mount | grep /mnt/data
# Should show /dev/mapper/data on /mnt/data
```

## Step 8: LUKS-encrypt and mount backup drive

Same procedure for the external USB drive (e.g. `/dev/sdb`):

```bash
lsblk  # verify which device is the backup drive

sudo cryptsetup luksFormat /dev/sdb
sudo cryptsetup luksOpen /dev/sdb backup
sudo mkfs.ext4 /dev/mapper/backup
sudo mkdir -p /mnt/backup
sudo mount /dev/mapper/backup /mnt/backup

sudo dd if=/dev/urandom of=/root/backup.key bs=1024 count=4
sudo chmod 600 /root/backup.key
sudo cryptsetup luksAddKey /dev/sdb /root/backup.key

BACKUP_UUID=$(sudo blkid -s UUID -o value /dev/sdb)
echo "backup UUID=$BACKUP_UUID /root/backup.key luks" | sudo tee -a /etc/crypttab
echo "/dev/mapper/backup /mnt/backup ext4 defaults,nofail 0 2" | sudo tee -a /etc/fstab

sudo update-initramfs -u
```

Keep the external drive physically plugged in at all times (except during rotation to off-site if you go that route).

## Step 9: Service directories

```bash
sudo mkdir -p /mnt/data/{immich,sync,coolify,dbdumps,ai-mirror,minecraft,rotki,paperless,forgejo,calcom,openclaw,nextjs-site,registry,vault,vaultwarden}
sudo chown -R $USER:$USER /mnt/data
```

## Step 10: Install Coolify

```bash
curl -fsSL https://cdn.coollabs.io/coolify/install.sh | sudo bash
```

Wait 5-10 minutes for all Coolify services to come up. When done:

```bash
# Verify
docker ps | grep coolify
```

Access from laptop (on Tailscale): `http://raccoonnest-main:8000`.

First-run wizard:
- Create admin account (use a strong password; save to Vaultwarden when up)
- Server name: `raccoonnest-main`
- Confirm

Continue configuration in [`coolify-setup.md`](./coolify-setup.md).

## Step 11: Documentation

From your laptop:
```bash
git clone https://github.com/timborovkov/raccoon-nest.git ~/runbook
```

On `raccoonnest-main`:
```bash
# Also clone for a local reference
mkdir -p ~/runbook
cd ~/runbook
git clone https://github.com/timborovkov/raccoon-nest.git .
```

Set up Syncthing (once deployed — next phase) to replicate `~/runbook` both ways.

## Step 12: CHANGELOG

```bash
cd ~/runbook
vim CHANGELOG.md
```

Add an entry:
```
## 2026-XX-XX — raccoonnest-main base install
- Ubuntu 24.04 LTS installed
- Base hardening: UFW, fail2ban, unattended-upgrades
- SSH key auth enabled
- Tailscale joined
- Docker installed
- Data + backup drives LUKS-encrypted with auto-unlock keyfiles
- Coolify installed at port 8000
```

```bash
git add CHANGELOG.md
git commit -m "Base install of raccoonnest-main"
git push
```

## Verification checklist

- [ ] `ssh tim@raccoonnest-main` works from laptop on cellular (via Tailscale)
- [ ] `sudo ufw status` shows default deny, SSH and tailscale0 allowed
- [ ] `sudo systemctl is-active fail2ban` returns "active"
- [ ] `mount | grep /mnt/data` shows the data drive mounted
- [ ] `mount | grep /mnt/backup` shows the backup drive mounted
- [ ] `docker ps` shows Coolify containers running
- [ ] Reboot the box, verify everything comes back up automatically (both drives auto-unlock, all services resume)
- [ ] CHANGELOG.md updated and pushed

## Troubleshooting

**SSH locked out:** From the physical console (monitor + keyboard), log in as `tim`, edit `/etc/ssh/sshd_config` to re-enable password auth temporarily, restart sshd, fix keys, restore config.

**Drive won't auto-unlock after reboot:** Check `/etc/crypttab` UUID matches `blkid -s UUID -o value /dev/sda`. Regenerate initramfs: `sudo update-initramfs -u -k all`. Reboot.

**Tailscale doesn't show device:** Check `sudo tailscale status`. If not running: `sudo systemctl restart tailscaled`. Re-login if prompted.

**Coolify install fails:** Check disk space (`df -h`). Coolify needs ~10GB minimum. Check logs: `sudo docker logs coolify`.

## Next runbooks

- [`cloudflare-setup.md`](./cloudflare-setup.md) — DNS + Email + Tunnel + Access
- [`coolify-setup.md`](./coolify-setup.md) — Coolify post-install configuration
- [`vaultwarden-setup.md`](./vaultwarden-setup.md) — deploy password manager
- [`backups-setup.md`](./backups-setup.md) — restic + B2 configuration
