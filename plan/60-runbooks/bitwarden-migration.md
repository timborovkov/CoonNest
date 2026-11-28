# Runbook: Migrate Passwords from Chrome + Apple Keychain to Vaultwarden

**Last updated:** 2026-04-18
**Time:** 45 min
**Prerequisites:** Vaultwarden deployed and running, Bitwarden clients logged in on laptop and phone

## Goal

Move all existing passwords out of Chrome's built-in manager and Apple Keychain, into Vaultwarden. Disable the built-in managers going forward.

## Step 1: Export from Chrome

**On your laptop (Chrome):**

1. Open `chrome://password-manager/settings` (new URL) or `chrome://settings/passwords` (older Chrome)
2. Find **Export passwords** → click Download file
3. Chrome prompts for your OS password for confirmation
4. Save as `chrome-passwords-YYYY-MM-DD.csv` somewhere **local only** (NOT iCloud Drive, NOT Syncthing — this file is plaintext passwords)
5. Note the path

## Step 2: Export from Safari / Apple Keychain

**On your Mac:**

1. Safari → File menu → **Export** → **Passwords** → save as CSV
2. OR: Open Passwords app (macOS Sequoia+) → File → Export Passwords → CSV
3. Save locally as `safari-passwords-YYYY-MM-DD.csv`

**On iOS 26+ (if you use iPhone as primary):**

1. Passwords app → tap gear icon → **Export Data to Another App**
2. Select Bitwarden — this uses the Fido Credential Exchange Protocol, imports directly without CSV
3. If this works, skip the CSV dance for iOS

## Step 3: Import Chrome CSV into Vaultwarden

1. Open Bitwarden web vault: `https://raccoonnest-main.<tailnet>.ts.net:8100` → log in
2. **Tools → Import Data**
3. Format: **Chrome (csv)**
4. File: select `chrome-passwords-YYYY-MM-DD.csv`
5. Folder: optionally create "Imported from Chrome" first for easy review
6. Import
7. Vaultwarden shows count imported (e.g., "150 items imported")

## Step 4: Import Safari CSV into Vaultwarden

1. Same UI: Tools → Import Data
2. Format: **Safari (csv)**
3. File: `safari-passwords-YYYY-MM-DD.csv`
4. Folder: "Imported from Keychain"
5. Import

## Step 5: Verify

1. Browse both folders in Vaultwarden web vault
2. Spot-check a few entries — do they have URL, username, password correctly?
3. Open a site in an incognito window, let Bitwarden extension fill — it should work

## Step 6: Deduplicate

Chrome and Keychain often overlap. Vaultwarden has a built-in duplicate finder:

1. Bitwarden web vault → Tools → **Reports → Exposed Passwords** (audits passwords against known breaches)
2. Also: Search + manual review
3. For duplicates: keep the most recent, delete the others

Take your time here. Don't hurry this step — it's a good opportunity to:
- Delete stale accounts you no longer have
- Update passwords that are in breach corpora
- Consolidate accounts you have multiple logins for

## Step 7: Delete the CSV files securely

⚠️ **Plaintext passwords on disk** are a risk. Securely delete:

```bash
# On Mac or Linux:
shred -uvz chrome-passwords-YYYY-MM-DD.csv
shred -uvz safari-passwords-YYYY-MM-DD.csv
```

On macOS without `shred`, use:
```bash
rm -P chrome-passwords-YYYY-MM-DD.csv
rm -P safari-passwords-YYYY-MM-DD.csv
```

Then empty the Trash.

**SSD caveat:** true secure deletion on modern SSDs is not guaranteed due to wear leveling. Good enough for this purpose (the files were only briefly on disk).

## Step 8: Disable Chrome password manager

**Chrome:**
1. `chrome://settings/passwords`
2. **Offer to save passwords: OFF**
3. **Auto Sign-in: OFF**
4. Scroll to Saved Passwords → click 3-dot menu next to each → Remove, OR select all → Delete all

You want Chrome to stop managing passwords entirely — Bitwarden extension is now the one true source.

## Step 9: Disable Keychain as password autofill

**macOS:**
1. System Settings → Passwords → **AutoFill passwords** → **OFF**
2. Or selectively: keep Keychain for **Wi-Fi passwords only** (which Bitwarden doesn't handle well); disable for app/site passwords.

**iOS:**
1. Settings → **Passwords** → **AutoFill Passwords** → disable Keychain, enable Bitwarden
2. Settings → Safari → AutoFill → make sure Passwords is handled by Bitwarden

**Keep iCloud Keychain enabled for:**
- Wi-Fi passwords (so your iPhone/Mac share Wi-Fi creds)
- Passkeys for things that demand them (some services don't play well with third-party passkey stores yet)

## Step 10: Move sensitive non-password items into Vaultwarden

Vaultwarden supports more than passwords:
- **Secure Notes** — API keys, server notes, recovery codes
- **Identities** — addresses, phone numbers for form fill
- **Credit Cards** — for autofill on trusted sites

Move things you've been keeping in notes apps, text files, etc., here.

**Also**: create a **Collection** called "Emergency Kit" and put into it:
- BIOS passwords for both boxes
- LUKS passphrases
- restic repository passphrase
- Backblaze B2 keys
- SSH keys fingerprints (not the keys themselves)
- Trezor PIN (memorized; seed never goes in Vaultwarden)

## Step 11: 2FA migration

If you had TOTP codes saved in Chrome or Keychain via authenticator apps:

1. In Vaultwarden, each entry has a **TOTP** field
2. Premium Bitwarden features include built-in TOTP, but self-hosted Vaultwarden supports it in the free tier by default
3. Re-scan each QR code (if the original service offers re-generating) OR export from Aegis/Raivo and import TOTP seeds

**Recommended:** keep TOTP in a **separate** authenticator app (Aegis/Raivo), not in Vaultwarden. This way, if your Vaultwarden is compromised, your 2FA is still independent. See `plan/50-credentials.md` for the 2FA strategy.

## Step 12: Quarterly cold backup starts now

In Vaultwarden web vault: Tools → **Export Vault** → format **JSON (encrypted)** → set export password (record on paper in sealed envelope, different from master password).

Save the encrypted file to your VeraCrypt USB in your backpack. Label: `vault-export-YYYY-MM-DD.json`.

Keep last 4 quarterly exports. Delete older.

Documented in [`bitwarden-cold-backup.md`](./bitwarden-cold-backup.md).

## Verification

- [ ] Chrome no longer offers to save passwords
- [ ] Apple Keychain disabled for AutoFill passwords (on Mac + iOS)
- [ ] All previously-saved passwords are accessible from Bitwarden extension on laptop, mobile app on phone
- [ ] 2FA migrated to Aegis/Raivo (separate from Vaultwarden) with backup codes printed
- [ ] Original CSV files securely deleted
- [ ] First cold backup exported to backpack USB

## Troubleshooting

**Chrome refuses to export:** Chrome Enterprise policies can disable export. Try `chrome://flags/#password-import-export` → Enable → restart Chrome.

**Some entries have blank URL/username:** Chrome/Keychain sometimes stores in unusual fields. Manually edit after import.

**Apple Passwords app (iOS 26+) doesn't show Export to Bitwarden option:** Bitwarden app might need to be open at least once first, or iOS version too old. Fall back to CSV export via Mac Safari.

**Extension autofill conflicts with Keychain:** disable Keychain autofill completely for sites (keep for Wi-Fi). On iOS Settings → Passwords → AutoFill Passwords → deselect Keychain.

## Related

- [`vaultwarden-setup.md`](./vaultwarden-setup.md) — deploying Vaultwarden
- [`bitwarden-cold-backup.md`](./bitwarden-cold-backup.md) — quarterly backup
- [`plan/50-credentials.md`](../50-credentials.md) — master credential registry structure
