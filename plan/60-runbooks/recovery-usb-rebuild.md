# Runbook: Rebuild Recovery USBs (Quarterly)

**Last updated:** 2026-04-18
**Frequency:** Every 3 months + after major architecture changes
**Time:** 45 min

## Why

The config, secrets, and repo snapshot on the Recovery USBs get stale. If you need to rehydrate 6 months after last rebuild, you'd be restoring an out-of-date state. Quarterly refreshes keep the USBs actually useful.

Also, USB sticks fail — the physical media degrades. Rewriting gives you a fresh-state stick.

## Quick procedure

Assumes you already have the original recovery bootstrap directory structure on both USBs.

### 1. Gather fresh inputs

```bash
cd ~/runbook
git pull

# Confirm you have current:
cat raccoonnest-config.json  # exists (gitignored real version)
# secrets.env should be on raccoonnest-main at a known location — scp it to laptop
```

### 2. Prep a fresh bootstrap directory

```bash
mkdir -p /tmp/raccoonnest-bootstrap-refresh
cd /tmp/raccoonnest-bootstrap-refresh

# Fresh repo snapshot
tar --exclude='.git' -czf raccoonnest-snapshot.tar.gz -C ~/runbook .

# Re-render critical PDFs
for doc in plan/00-architecture.md plan/60-runbooks/full-setup-main.md plan/60-runbooks/full-setup-ai.md plan/60-runbooks/restore-from-backup.md plan/60-runbooks/cloudflare-setup.md plan/60-runbooks/backups-setup.md plan/60-runbooks/recovery-usb-use.md; do
    pandoc -o "$(basename $doc .md).pdf" ~/runbook/$doc
done

# Fresh bootstrap scripts
cp ~/runbook/scripts/bootstrap*.sh .
chmod +x bootstrap*.sh

# Fresh README
cp ~/runbook/RECOVERY-USB-README.txt README.txt  # or rewrite inline
```

### 3. Re-encrypt config + secrets

```bash
AGE_PUB=$(cat ~/age-public-key.txt)

# Copy fresh config from raccoonnest-main:
scp tim@raccoonnest-main:/home/tim/runbook/raccoonnest-config.json ./
scp tim@raccoonnest-main:/root/secrets.env ./

age -r "$AGE_PUB" -o raccoonnest-config.json.age raccoonnest-config.json
age -r "$AGE_PUB" -o secrets.env.age secrets.env

# Securely delete plaintext
shred -uvz raccoonnest-config.json secrets.env
```

### 4. Sync to both USBs

For each USB:
```bash
# Plug USB A (MAIN stick)
sudo mount /dev/sdX3 /mnt/usb

# Delete old bootstrap content, copy fresh
sudo rm -rf /mnt/usb/raccoonnest-bootstrap
sudo cp -r /tmp/raccoonnest-bootstrap-refresh /mnt/usb/raccoonnest-bootstrap
sudo sync
sudo umount /mnt/usb

# Unplug, plug USB B (AI stick), repeat
```

### 5. Clean up laptop

```bash
shred -uvz /tmp/raccoonnest-bootstrap-refresh/raccoonnest-snapshot.tar.gz
rm -rf /tmp/raccoonnest-bootstrap-refresh
```

Snapshot.tar.gz doesn't contain secrets but securely deleting everything is good hygiene.

### 6. Test one stick

Boot a VM (VirtualBox, QEMU, whatever) from the USB. Verify the installer loads and the data partition shows the fresh bootstrap folder. Don't complete install.

### 7. Update sticker

Change date on each USB's label (sticker or masking-tape marker). Current date = last refresh date. Helps you notice if you skipped a quarter.

### 8. Update CHANGELOG

```bash
vim ~/runbook/CHANGELOG.md
```

Add:
```
## 2026-XX-XX — Recovery USBs rebuilt
- Both sticks refreshed with current repo + config + secrets
- Next rebuild: 2026-XX-XX (3 months out)
```

Commit and push.

## If the USB is dead

If you plug in for a rebuild and the USB is unreadable:
- Do not panic — the other USB is fine, and B2 + GitHub are your authoritative sources
- Throw away dead USB
- Buy a new one (€10-15)
- Build from scratch per [`recovery-usb-build.md`](./recovery-usb-build.md)

## Related

- [`recovery-usb-build.md`](./recovery-usb-build.md) — initial build
- [`recovery-usb-use.md`](./recovery-usb-use.md) — how to use them
- [`file-encryption.md`](./file-encryption.md) — age tooling
