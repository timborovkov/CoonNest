# Runbook: Bitwarden Cold Backup (Quarterly)

**Last updated:** 2026-04-18
**Frequency:** Every 3 months + after major secret rotation
**Time:** 10 min

## Why

Vaultwarden lives on `raccoonnest-main`. If RaccoonNest is compromised or destroyed and both Recovery USBs fail, you need an independent, offline copy of the vault. The encrypted USB in your backpack is that copy.

## Procedure

1. On laptop, open `https://raccoonnest-main.<tailnet>.ts.net:8100` → log in
2. Tools → **Export Vault**
3. Format: **JSON (Encrypted)**
4. File password: different from master password. Generate with `openssl rand -base64 24`. Record on paper in sealed envelope; do NOT store in Vaultwarden (chicken-and-egg).
5. Click Export → download file
6. Rename to `vault-export-YYYY-MM-DD.json`
7. Plug in VeraCrypt USB from backpack
8. Mount VeraCrypt volume (enter VeraCrypt passphrase from sealed envelope)
9. Copy the file into `vault-backups/` folder on the volume
10. Keep the last 4 exports (rolling 12 months); delete older
11. Unmount VeraCrypt volume, physically unplug USB
12. Securely delete the local download:
    ```bash
    shred -uvz ~/Downloads/vault-export-*.json
    ```

## To restore later

1. Stand up fresh Vaultwarden (or use hosted Bitwarden at bitwarden.com for emergency access)
2. Tools → Import Data → Format **Bitwarden (json)** → provide file password
3. Re-enable 2FA (export doesn't include 2FA tokens)

## Verification

After each export: open the encrypted JSON in a text editor to confirm it's not obviously corrupted (should be valid JSON, encrypted fields). Full verification would require importing, which is overkill for quarterly checks.

## Related

- [`vaultwarden-setup.md`](./vaultwarden-setup.md)
- [`bitwarden-migration.md`](./bitwarden-migration.md)
