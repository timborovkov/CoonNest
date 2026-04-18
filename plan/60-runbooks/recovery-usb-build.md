# Runbook: Build Recovery USBs

**Last updated:** 2026-04-18
**Time:** 1-2 hours first time
**Prerequisites:** Two 64GB USB sticks, age keypair generated, B2 backups working, GitHub repo current

## What lives on each Recovery USB

```
USB stick (64 GB, Ubuntu-bootable)
├── [bootable partition with Ubuntu Server 24.04 ISO]
└── [data partition with:]
    └── raccoonnest-bootstrap/
        ├── README.txt                        Plain-text "if you're reading this..."
        ├── 00-architecture.pdf               Printed plan (PDF for bootability)
        ├── full-setup-main.pdf
        ├── full-setup-ai.pdf
        ├── restore-from-backup.pdf
        ├── cloudflare-setup.pdf
        ├── backups-setup.pdf
        ├── raccoonnest-config.json.age          age-encrypted real config
        ├── secrets.env.age                   age-encrypted secrets bundle
        ├── bootstrap.sh                      Top-level dispatcher
        ├── bootstrap-main.sh                 Main-specific
        ├── bootstrap-ai.sh                   Any AI box
        └── raccoonnest-snapshot.tar.gz          Latest repo snapshot
```

**The age private key is NOT on the USB.** It lives in:
- Vaultwarden (primary)
- VeraCrypt USB in backpack (cold copy)
- Sealed paper envelope at home (emergency)

The recovery USB alone is useless without the age key.

## Step 1: Flash bootable Ubuntu

On laptop, use `balena etcher` or `dd`:

```bash
# Download Ubuntu Server 24.04 LTS
wget https://releases.ubuntu.com/24.04/ubuntu-24.04-live-server-amd64.iso

# Identify your USB stick
lsblk
# (make sure you know which device — flashing the wrong one wipes your laptop SSD)

# Flash (replace /dev/sdX with your USB device)
sudo dd if=ubuntu-24.04-live-server-amd64.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

Ubuntu installer will take most of the USB (~2 GB used, rest left as "unused" free space after the ISO partition).

## Step 2: Add a data partition on remaining free space

The dd'd ISO leaves unallocated space on the USB. Add a FAT32 partition there:

```bash
sudo fdisk /dev/sdX
# Press: p (print) — you'll see the Ubuntu ISO partition(s)
# Press: n (new partition), accept defaults for start/end to fill remaining
# Press: t (change type), choose 'c' (W95 FAT32 LBA)
# Press: w (write)

sudo mkfs.vfat -F 32 -n RACCOONNEST /dev/sdX3  # or whatever the new partition is
```

Mount and add bootstrap files:
```bash
sudo mkdir -p /mnt/usb
sudo mount /dev/sdX3 /mnt/usb
```

## Step 3: Prepare the bootstrap directory

On your laptop, outside the repo:

```bash
mkdir raccoonnest-bootstrap
cd raccoonnest-bootstrap
```

### Snapshot the repo

```bash
cd ~/runbook
git pull
tar --exclude='.git' -czf ../raccoonnest-bootstrap/raccoonnest-snapshot.tar.gz .
cd ../raccoonnest-bootstrap
```

### Export PDFs of key docs

Use `pandoc` to render:
```bash
for doc in plan/00-architecture.md plan/60-runbooks/full-setup-main.md plan/60-runbooks/full-setup-ai.md plan/60-runbooks/restore-from-backup.md plan/60-runbooks/cloudflare-setup.md plan/60-runbooks/backups-setup.md; do
    pandoc -o "$(basename $doc .md).pdf" "$doc"
done
```

### Copy bootstrap scripts

```bash
cp ~/runbook/scripts/bootstrap.sh .
cp ~/runbook/scripts/bootstrap-main.sh .
cp ~/runbook/scripts/bootstrap-ai.sh .
chmod +x bootstrap*.sh
```

### age-encrypt the config + secrets

The "real" `raccoonnest-config.json` and `secrets.env` are on `raccoonnest-main` (gitignored). Fetch them:

```bash
# On raccoonnest-main:
sudo cat /home/tim/runbook/raccoonnest-config.json  # copy to laptop
sudo cat /root/secrets.env  # if it exists; otherwise build from Vaultwarden contents
```

Manually assemble `secrets.env`:
```bash
cat > secrets.env << 'EOF'
export B2_ACCOUNT_ID="..."
export B2_ACCOUNT_KEY="..."
export RESTIC_PASSWORD="..."
export TAILSCALE_AUTH_KEY="tskey-auth-..."   # generate in Tailscale UI with "reusable" + preauth
export OPENAI_API_KEY="..."
export RESEND_API_KEY="..."
export CLOUDFLARE_API_TOKEN="..."
export OPENCLAW_GATEWAY_TOKEN="..."
export TELEGRAM_BOT_TOKEN="..."
# ... everything else from Vaultwarden
EOF
```

Encrypt:
```bash
AGE_PUB=$(cat ~/age-public-key.txt)
age -r "$AGE_PUB" -o raccoonnest-config.json.age raccoonnest-config.json
age -r "$AGE_PUB" -o secrets.env.age secrets.env

# Securely delete plaintext
shred -uvz raccoonnest-config.json secrets.env
```

### Write README.txt

```bash
cat > README.txt << 'EOF'
RaccoonNest Recovery USB
=====================

This USB can rehydrate a RaccoonNest box from a fresh machine.

If you're reading this in an emergency:

1. Plug USB into the machine to be recovered.
2. Boot from USB (F12 boot menu → UEFI USB).
3. Install Ubuntu Server 24.04 using the on-disk instructions
   (see full-setup-main.pdf or full-setup-ai.pdf).
4. Once installed and rebooted into Ubuntu:
   - Plug USB back in
   - sudo mount /dev/sdX3 /mnt/usb   (find right device via lsblk)
   - cd /mnt/usb/raccoonnest-bootstrap
   - You need the age private key. It's in:
       * Bitwarden/Vaultwarden → Emergency Kit → age-private-key
       * VeraCrypt USB in Tim's backpack → age-key.txt
       * Sealed envelope at home → written on paper
   - ./bootstrap.sh
5. Follow the prompts.

Rough timeline:
   - Ubuntu install: 15-30 min
   - Bootstrap + B2 restore: 30-90 min depending on data size
   - Verification + service checks: 30 min

Contact: <your-inbox> / +358 400 998404

Full repo: github.com/timborovkov/raccoon-nest
EOF
```

## Step 4: Copy everything to USB

```bash
sudo cp -r raccoonnest-bootstrap /mnt/usb/
sudo sync
sudo umount /mnt/usb
```

## Step 5: Label the USB

Physical sticker on the USB:
- "RaccoonNest Recovery · MAIN" (or AI)
- Date: `2026-04-18`
- Tiny text: "age key required — Vaultwarden or backpack"

## Step 6: Verify by test-booting

On a spare machine or a VM:
1. Boot from USB
2. Start Ubuntu install (don't complete — just verify installer loads and installer can see the USB's data partition)
3. Press Ctrl+Alt+T in installer to drop to shell
4. `mount /dev/sdX3 /tmp/usb && ls /tmp/usb/raccoonnest-bootstrap/`
5. Should see all the files

Don't complete a real install on your spare. Just verify the USB is usable.

## Step 7: Repeat for second USB

Do exactly the same for the AI stick, labeling it "RaccoonNest Recovery · AI".

Contents are **the same** on both sticks (one is redundancy for the other). The label tells you which box it's intended for, but either stick can rehydrate either box via the `bootstrap.sh` dispatcher.

## Step 8: Store in separate physical locations

- MAIN stick: desk drawer
- AI stick: different drawer (or safe, or closet — just not the same drawer)

## Step 9: Calendar reminder

Set recurring calendar event: "Rebuild RaccoonNest Recovery USBs" every 3 months.

## Verification

- [ ] Both sticks built, labeled
- [ ] `raccoonnest-bootstrap/` directory present on the data partition
- [ ] `raccoonnest-config.json.age` and `secrets.env.age` present (and not their plaintext versions)
- [ ] Snapshot tarball extractable (test on laptop)
- [ ] USB boots to Ubuntu installer when you insert it
- [ ] README.txt readable
- [ ] Stored in physically separate locations

## Related

- [`recovery-usb-use.md`](./recovery-usb-use.md) — how to actually rehydrate
- [`recovery-usb-rebuild.md`](./recovery-usb-rebuild.md) — quarterly refresh procedure
- [`file-encryption.md`](./file-encryption.md) — age workflow
