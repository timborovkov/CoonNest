# Runbook: File Encryption with `age`

**Last updated:** 2026-04-18

## What age is for

Single files you want encrypted at rest. Scanned passport, a specific PDF, an ssh key backup, a `secrets.env` for bootstrap. Simpler than GPG, modern primitives, one tool, done.

## One-time: generate keypair

```bash
age-keygen -o ~/age-key.txt
```

Output contains:
- Line 1 (comment): creation date
- Line 2: public key starting with `age1...`
- Line 3: private key starting with `AGE-SECRET-KEY-1...`

**Handling the private key:**
- Move to `/root/age-key.txt` with mode 600: `sudo mv ~/age-key.txt /root/ && sudo chmod 600 /root/age-key.txt`
- Also save a copy on your VeraCrypt backpack USB
- Record public key in `plan/50-credentials.md` (the public key is public — safe in git)
- Also record public key in your head or on paper for quick reference

## Encrypt a file

```bash
# Using your public key:
age -r age1xxxyyy... -o passport.pdf.age passport.pdf

# Now passport.pdf.age is safe to store anywhere.
# Delete the plaintext:
shred -uvz passport.pdf
```

## Decrypt

```bash
age -d -i /root/age-key.txt -o passport.pdf passport.pdf.age
```

## Multiple recipients

For a file you want yourself AND another trusted person to be able to decrypt:
```bash
age -r age1yours... -r age1theirs... -o shared-doc.pdf.age shared-doc.pdf
```

Either key can decrypt.

## Passphrase mode (no keypair needed)

For quick ad-hoc encryption:
```bash
age -p -o secret.txt.age secret.txt
# Prompts for passphrase

age -d -o secret.txt secret.txt.age
# Same passphrase
```

Less secure (passphrases are weaker than keys) but useful when a counterparty doesn't have `age`.

## Integration uses in RaccoonNest

### Bootstrap secrets

`secrets.env` on the recovery USB is encrypted:
```bash
# Before copying to USB:
age -r "$(cat /root/age-public-key.txt)" -o secrets.env.age secrets.env
shred -uvz secrets.env
cp secrets.env.age /path/to/recovery-usb/raccoonnest-bootstrap/
```

`bootstrap.sh` prompts for the age private key file path, decrypts to `/tmp`, uses, shreds after.

### Paperless backup exports

When doing a quarterly Paperless export, age-encrypt the bundle before copying to the backpack USB.

### Random sensitive file

Anything you want safe at rest: scanned documents, recovery info, whatever. age it, store the `.age` file in `/mnt/data/sync` (so it gets Syncthing-replicated, restic-backed-up), decrypt on demand.

## Key rotation

You'd want to rotate if:
- You suspect the private key leaked
- A trusted person with the key is no longer trusted

Procedure:
1. Generate new keypair
2. Decrypt all files with old key
3. Re-encrypt with new key
4. Securely delete old key (shred the file on all locations + paper copies)

Not a frequent operation. Only on actual incidents.

## Related

- [`file-encryption.md`](./file-encryption.md) (this file)
- [`cryptomator-setup.md`](./cryptomator-setup.md) — GUI vault alternative
- [`mount-vault.md`](./mount-vault.md) — LUKS vault for bulk sensitive data
