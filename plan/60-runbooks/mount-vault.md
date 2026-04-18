# Runbook: LUKS Vault SSD (Physical-Separation Sensitive Data)

**Last updated:** 2026-04-18

## Purpose

A small USB-C SSD (Samsung T7 250GB), LUKS-encrypted, used only for **genuinely sensitive** data that needs physical separation. Passport scans, banking docs, original signing PDFs, anything where "encrypted on RaccoonNest's data drive" isn't enough because you want "physically not there when not in use."

## First-time setup

**⚠️ This wipes the SSD. Make sure it's the right one.**

Plug SSD into `raccoonnest-main`:
```bash
lsblk
# Identify the SSD — e.g., /dev/sdc
```

Format:
```bash
sudo cryptsetup luksFormat /dev/sdc
# Type YES, choose a strong passphrase
# — Save passphrase in Vaultwarden
# — Intentionally NOT adding a keyfile; passphrase-only so SSD is useless without you typing
```

Create filesystem:
```bash
sudo cryptsetup luksOpen /dev/sdc vault
sudo mkfs.ext4 -L vault /dev/mapper/vault
sudo cryptsetup luksClose vault
```

## Normal use

### Plug in + mount

```bash
sudo cryptsetup luksOpen /dev/sdc vault
# Enter passphrase from Vaultwarden

sudo mkdir -p /mnt/vault
sudo mount /dev/mapper/vault /mnt/vault
```

### Access

```bash
# Add/read files as normal
sudo cp passport-scan.pdf /mnt/vault/
sudo ls /mnt/vault/
```

### Unmount + remove

```bash
sudo umount /mnt/vault
sudo cryptsetup luksClose vault
# Now physically unplug the SSD
```

Store unplugged in drawer or take with you.

## Backup

The vault is backed up via restic **only while mounted**. The backup script checks:
```bash
if mountpoint -q /mnt/data/vault; then
    restic backup /mnt/data/vault --tag vault
fi
```

So: mount while running backup.sh if you want a fresh vault snapshot. Otherwise, backups reflect the last time you had it mounted.

Alternative: mount at `/mnt/data/vault` (a subdirectory of the main data drive path). Backup script automatically includes it when mounted.

## "Destroy" — physical destruction

For the day you need to permanently delete vault contents:
1. Unplug SSD
2. Drill multiple holes through the NAND chip(s)
3. OR bend SSD board with pliers until broken
4. OR take to an e-waste recycler that destroys before recycling

LUKS passphrase no longer matters — the physical storage is gone.

## Passphrase loss

If you forget the passphrase, the vault is gone. No recovery. Two paper copies of the passphrase are worth the paranoia — sealed envelope at home + Vaultwarden.

## Related

- [`file-encryption.md`](./file-encryption.md)
- [`cryptomator-setup.md`](./cryptomator-setup.md)
- [`secure-deletion.md`](./secure-deletion.md)
