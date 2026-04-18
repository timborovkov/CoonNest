# Runbook: Secure Deletion (with the SSD caveat)

**Last updated:** 2026-04-18

## The SSD caveat upfront

Modern SSDs use **wear leveling**: when you write to "block X," the SSD controller may actually write to a different physical NAND cell, remapping behind your back. When you overwrite "block X" with zeros, the original cell containing the old data might still be intact on the chip — the controller just stopped pointing at it.

**What this means:** `shred` and `dd if=/dev/urandom of=file` are **unreliable on SSDs**. They work on spinning-platter HDDs. They are best-effort on SSDs.

## What to use when

### Single file on HDD (or you accept SSD best-effort)

```bash
shred -uvz /path/to/file
```
- `-u` — unlink after overwriting
- `-v` — verbose
- `-z` — final pass with zeros (makes it less obvious the file was shredded)

Default is 3 overwrite passes. More passes don't meaningfully improve security on modern hardware.

### Whole drive — spinning disk

```bash
sudo shred -vz -n 3 /dev/sdX
# Wipes the whole disk with 3 passes
```

Hours to days depending on drive size.

### Whole drive — SSD

Use the SSD's built-in **Secure Erase** (ATA command) instead of shred:
```bash
sudo hdparm --user-master u --security-set-pass PASS /dev/sdX
sudo hdparm --user-master u --security-erase PASS /dev/sdX
```

Check if SSD supports it first:
```bash
sudo hdparm -I /dev/sdX | grep -i "secure erase"
```

### LUKS-encrypted drive — "crypto-shredding"

If data is on a LUKS-encrypted drive, you have a shortcut: **destroy the LUKS header**. Without the header, the data is cryptographically inaccessible forever.

```bash
# DANGER: this makes the drive permanently unreadable unless you have a header backup
sudo cryptsetup erase /dev/sdX
# OR overwrite just the LUKS header (first 2 MB):
sudo dd if=/dev/urandom of=/dev/sdX bs=1M count=2
```

This is way faster than shredding the whole drive and equally effective: even with physical access to the NAND, the data is encrypted with a key that no longer exists.

### A single sensitive file you can't safely shred on SSD

Options:
1. Put it on the **LUKS vault SSD** ([`mount-vault.md`](./mount-vault.md)). Deletion = destroy the SSD.
2. Re-encrypt the data volume key: `cryptsetup luksChangeKey /dev/sda` — old encryption key is replaced, so old NAND cells become cryptographically unreadable.
3. Accept that on a personal SSD with full-disk encryption and good OPSEC, deleted files are probably unreadable in practice. Threat model matters.

## The workflow for RaccoonNest

### Normal delete
```bash
rm sensitive-file.pdf
```
Fine for most cases since everything is on LUKS-encrypted drives. An attacker physically acquiring the drive and decrypting would see the deleted file in free space. But that attacker already got past the LUKS key, so they have bigger things.

### Higher-stakes delete
1. Put sensitive data on the LUKS vault SSD only
2. When done with it: `rm` + physically unplug + store
3. When permanently deleting: physically destroy the vault SSD

### Nuclear option for a whole drive
Crypto-shred the LUKS header (see above).

## Don't

- Don't trust `rm -P` or `shred` on SSDs for anything truly sensitive. Use the vault SSD + physical destruction.
- Don't SSH in from a suspect network, type `shred`, and assume you're safe. If the system is compromised, data is already leaked.

## Related

- [`mount-vault.md`](./mount-vault.md)
- [`file-encryption.md`](./file-encryption.md)
