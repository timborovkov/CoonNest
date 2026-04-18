# Runbook: Cryptomator Vault (GUI)

**Last updated:** 2026-04-18

## What Cryptomator is for

A GUI-friendly encrypted vault that mounts as a regular folder on your devices. Good for: sensitive PDFs you want available on phone + laptop, encrypted at rest, syncable through Syncthing.

Not for: single-file quick encryption (use `age`). Not for: physical-separation secrets (use the LUKS vault SSD).

## Option A: Cryptomator on your laptop/phone only

Simplest. No deployment on RaccoonNest.

1. Install Cryptomator app: `cryptomator.org/downloads/`
   - Mac/Windows/Linux desktop
   - iOS and Android (both have one-time purchase ~€15 or free with self-signed builds)
2. Create a vault → choose location **inside your Syncthing folder** (e.g., `~/Sync/cryptomator-vault/`)
3. Set strong passphrase — save to Vaultwarden
4. Cryptomator creates an encrypted folder structure (random-named files, no filenames leaked)
5. Unlock it in the app → it mounts as a drive/folder (`V:` on Windows, `/Volumes/vault` on Mac)
6. Drop files in — they're encrypted on disk automatically
7. Syncthing replicates the encrypted blobs to `raccoonnest-main` and other devices
8. On phone: same Syncthing folder syncs → open vault in phone Cryptomator app with passphrase

## Option B: Cryptomator as a Coolify service

If you want vault-serving directly from RaccoonNest (rare, only if you want to access via browser / API):

Coolify → Docker Compose:

```yaml
services:
  cryptomator-hub:
    image: ghcr.io/cryptomator/hub:latest
    container_name: cryptomator-hub
    ports: ["8130:80"]
    volumes:
      - /mnt/data/cryptomator/config:/config
      - /mnt/data/cryptomator/vaults:/vaults
    environment:
      - HUB_URL=https://cryptomator.<primary-domain>
```

This is Cryptomator Hub, the enterprise-facing server. Overkill for personal. **Option A is what you want.**

## Backup behavior

Since the vault lives inside `/mnt/data/sync` (Syncthing), it's automatically backed up under the `files` restic tag — as encrypted blobs. Meaning: an attacker who gets your restic passphrase still can't read the vault without the Cryptomator passphrase.

## When to use vs LUKS vault SSD

| Use case | Tool |
|---|---|
| PDFs accessible on phone + laptop, synced | Cryptomator |
| Tax records you touch once a year | Cryptomator |
| Passport scan for quick reference | Cryptomator (or age single file) |
| Banking backup files, huge data set | LUKS vault SSD (physical separation matters) |
| 1-3 small files to send to someone | age with passphrase mode |

## Passphrase management

- Main passphrase in Vaultwarden
- Backup on paper in sealed envelope

If you lose the passphrase, the vault contents are gone. No recovery.

## Related

- [`file-encryption.md`](./file-encryption.md) — age
- [`mount-vault.md`](./mount-vault.md) — LUKS vault SSD
