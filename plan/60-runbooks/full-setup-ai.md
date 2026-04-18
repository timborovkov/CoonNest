# Runbook: Full Setup of `raccoonnest-ai-1`

**Last updated:** 2026-04-18
**Time:** 2-3 hours
**Prerequisites:** Hardware assembled (GPU installed), Ubuntu installer USB, `raccoonnest-main` operational and on Tailscale

## Overview

Same base setup as `raccoonnest-main` (Ubuntu + SSH + UFW + Tailscale + Docker) plus NVIDIA drivers and container toolkit. See [`full-setup-main.md`](./full-setup-main.md) for the shared steps — this runbook covers **only what's different**.

## Step 1: Ubuntu install

Identical to `full-setup-main.md` Step 1, except:
- Hostname: **`raccoonnest-ai-1`**
- **Do not install NVIDIA drivers during Ubuntu installer** — we'll do it cleanly post-install
- Import SSH keys from GitHub: yes (`timborovkov`)

Verify IP matches router DHCP reservation (e.g., `192.168.1.51`).

## Step 2: Base hardening

Follow `full-setup-main.md` Steps 2-5 identically (apt upgrade, essential tools, SSH key lockdown, UFW, Tailscale with `--ssh`).

**One difference:** do NOT yet deploy Coolify here. Coolify runs on `raccoonnest-main` only; this box will be added as a "Coolify Server" later.

## Step 3: NVIDIA drivers

```bash
# Ubuntu's official driver manager — picks the right version for your GPU
sudo ubuntu-drivers autoinstall

# Reboot to activate
sudo reboot
```

After reboot, verify:
```bash
nvidia-smi
```

Should print GPU model, driver version, CUDA version, and current utilization.

If `nvidia-smi` is not found or errors:
- `sudo apt install nvidia-driver-550` (or latest server branch)
- Check `sudo dkms status`
- Secure Boot must be **disabled** (NVIDIA kernel modules aren't signed)

## Step 4: NVIDIA Container Toolkit

Lets Docker containers access the GPU.

```bash
distribution=$(. /etc/os-release;echo $ID$VERSION_ID)

curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | \
    sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg

curl -s -L https://nvidia.github.io/libnvidia-container/$distribution/libnvidia-container.list | \
    sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' | \
    sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list

sudo apt update
sudo apt install -y nvidia-container-toolkit

sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
```

Test:
```bash
docker run --rm --gpus all nvidia/cuda:12.4.0-base-ubuntu22.04 nvidia-smi
```

Should print the same GPU info from inside the container.

## Step 5: Docker

Already installed per base hardening. Verify:
```bash
docker ps
```

## Step 6: LUKS-encrypt data drive

Same as `full-setup-main.md` Step 7, but the device is typically the NVMe you installed for model storage (e.g., `/dev/nvme1n1`):

```bash
lsblk
# Identify the unused NVMe (the OS is on nvme0n1; the new one is nvme1n1)

sudo cryptsetup luksFormat /dev/nvme1n1
sudo cryptsetup luksOpen /dev/nvme1n1 data
sudo mkfs.ext4 /dev/mapper/data
sudo mkdir -p /mnt/data
sudo mount /dev/mapper/data /mnt/data

# Keyfile auto-unlock
sudo dd if=/dev/urandom of=/root/data.key bs=1024 count=4
sudo chmod 600 /root/data.key
sudo cryptsetup luksAddKey /dev/nvme1n1 /root/data.key

DATA_UUID=$(sudo blkid -s UUID -o value /dev/nvme1n1)
echo "data UUID=$DATA_UUID /root/data.key luks" | sudo tee -a /etc/crypttab
echo "/dev/mapper/data /mnt/data ext4 defaults,nofail 0 2" | sudo tee -a /etc/fstab
sudo update-initramfs -u
```

No separate `/mnt/backup` — AI-1 doesn't need a local backup drive. Its data is backed up by `raccoonnest-main` via rsync over tailnet.

## Step 7: Service directories

```bash
sudo mkdir -p /mnt/data/{notebooks,lora-outputs,training-data,models,comfyui,whisper-cache,kokoro-cache,open-webui}
sudo chown -R $USER:$USER /mnt/data
```

## Step 8: SSH key from `raccoonnest-main` for rsync backups

So `raccoonnest-main`'s backup script can pull data from here:

On `raccoonnest-main`:
```bash
# If not already generated:
sudo ssh-keygen -t ed25519 -f /root/.ssh/id_ed25519 -N ""

# Display the pubkey:
sudo cat /root/.ssh/id_ed25519.pub
```

On `raccoonnest-ai-1`, add that pubkey to `~/.ssh/authorized_keys` for user `tim`:
```bash
echo "ssh-ed25519 AAAAC... root@raccoonnest-main" >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
```

Test from `raccoonnest-main`:
```bash
sudo ssh tim@raccoonnest-ai-1 "hostname"
# Should print: raccoonnest-ai-1
```

## Step 9: Install Ollama (bare-metal, not containerized)

```bash
curl -fsSL https://ollama.com/install.sh | sh
```

Configure to listen on all interfaces (for tailnet access) and store models on data drive:

```bash
sudo systemctl edit ollama.service
```

Add:
```
[Service]
Environment="OLLAMA_HOST=0.0.0.0:11434"
Environment="OLLAMA_MODELS=/mnt/data/models"
```

```bash
sudo systemctl daemon-reload
sudo systemctl restart ollama
```

Pull starter models:
```bash
ollama pull llama3.2:3b
ollama pull qwen2.5:7b
ollama pull qwen2.5:14b
# On 3090 / if VRAM allows:
ollama pull gpt-oss:20b
```

## Step 10: ASCII identity

Same motd + figlet pattern as main, but branded for AI-1:

```bash
sudo apt install -y figlet landscape-common
# motd text copied from repo later via Coolify sync or git clone
```

## Step 11: Verification

- [ ] `ssh tim@raccoonnest-ai-1` works from phone on cellular (via Tailscale)
- [ ] `nvidia-smi` shows GPU
- [ ] `docker run --rm --gpus all nvidia/cuda:12.4.0-base-ubuntu22.04 nvidia-smi` works
- [ ] `mount | grep /mnt/data` shows data drive
- [ ] `curl http://localhost:11434/api/tags` lists pulled models
- [ ] `ssh tim@raccoonnest-ai-1` works from `raccoonnest-main` passwordlessly (key auth)
- [ ] Reboot: everything comes back automatically

## Troubleshooting

**`nvidia-smi` errors:** driver version mismatch with kernel. `sudo apt purge 'nvidia-*' && sudo apt autoremove && sudo ubuntu-drivers autoinstall && sudo reboot`.

**Container can't see GPU:** `nvidia-ctk` config not applied. Re-run `sudo nvidia-ctk runtime configure --runtime=docker`, restart Docker.

**Ollama can't find GPU:** check `ollama ps` — if running on CPU, check `nvidia-smi` shows Ollama using GPU memory. Driver issue most likely.

## Next runbooks

- [`ai-services-setup.md`](./ai-services-setup.md)
- [`add-coolify-server.md`](./add-coolify-server.md)
