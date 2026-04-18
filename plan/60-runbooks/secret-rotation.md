# Runbook: Secret Rotation

**Last updated:** 2026-04-18

Rotating a secret means: generate a new value, configure the service to use it, retire the old value everywhere it's referenced, and update Vaultwarden.

## Master rotation schedule

| Secret | Cadence | Trigger | Method |
|---|---|---|---|
| OpenClaw gateway token | monthly | cron reminder | [Manual §OpenClaw gateway](#openclaw-gateway-token) |
| OpenAI API key | quarterly | cron reminder | [Manual §OpenAI](#openai-api-key) |
| Telegram bot token | quarterly | cron reminder | [Manual §Telegram](#telegram-bot-token) |
| GitHub PAT used by OpenClaw | quarterly | cron reminder | [Manual §GitHub PAT](#github-personal-access-token) |
| ntfy topic | on suspected leak | ad-hoc | [Manual §ntfy](#ntfy-topic) |
| Coolify admin password | yearly | Jan reminder | [Manual §Coolify admin](#coolify-admin-password) |
| Vaultwarden admin token | yearly | Jan reminder | [Manual §Vaultwarden admin](#vaultwarden-admin-token) |
| B2 application key | yearly | Jan reminder | [Manual §B2 key](#backblaze-b2-application-key) |
| Resend API key | yearly | Jan reminder | [Manual §Resend](#resend-api-key) |
| Cloudflare API token | yearly | Jan reminder | [Manual §CF token](#cloudflare-api-token) |
| CF Access service token (Ollama API) | yearly | Jan reminder | [Manual §CF Access](#cf-access-service-tokens) |
| SSH keys (per device) | every 2 years or on loss | manual | [`ssh-key-management.md`](./ssh-key-management.md) |
| LUKS passphrases | every 3 years or on suspected compromise | manual | [Manual §LUKS](#luks-passphrases) |
| restic repo passphrase | on suspected compromise only | ad-hoc | [Manual §restic](#restic-repo-passphrase) |
| age keypair | on suspected compromise only | ad-hoc | [Manual §age](#age-keypair) |
| Vaultwarden master password | ~5 years or on suspected compromise | manual | [Manual §Vaultwarden master](#vaultwarden-master-password) |

Everything marked "yearly Jan reminder" batches into the yearly rotation day per [`ongoing-maintenance.md`](./ongoing-maintenance.md).

## General pattern

Every rotation follows the same shape:

1. **Generate** new secret
2. **Store in Vaultwarden** (new entry or updated)
3. **Configure service** to use new secret (often: edit Coolify env var, redeploy)
4. **Verify** new secret works end-to-end
5. **Revoke old secret** at the source
6. **Update dependent systems** that used the old secret
7. **CHANGELOG entry**

If step 4 fails, DON'T continue to step 5. Roll back and debug first.

## Per-secret procedures

### OpenAI API key

**Generate:**
```
platform.openai.com → API keys → + Create new secret key
Name: "raccoonnest-openclaw-YYYY-Q_N"
Permission: Restricted → minimum needed (probably just "Model capabilities: write", "All endpoints: read")
```

**Configure:**
- Vaultwarden: update "openai-api-key" entry
- Coolify: Application `openclaw` → Env vars → update `OPENAI_API_KEY` → redeploy
- If used elsewhere (directly from laptop, scripts): update those too

**Verify:**
- Open Telegram, ping OpenClaw: "What's my GitHub status?" — OpenClaw uses OpenAI behind the scenes; if it responds, key works

**Revoke:**
- platform.openai.com → API keys → old key → Revoke

**Update dependent:**
- None if only OpenClaw uses it; otherwise grep repo for hardcoded references (should be none; use env vars)

---

### Telegram bot token

**Generate:**
- Telegram → `@BotFather` → `/revoke` on old bot or `/newbot` for fresh one
- Copy new token

**Configure:**
- Vaultwarden: update "telegram-bot-token"
- Coolify: OpenClaw env vars → update `TELEGRAM_BOT_TOKEN` → redeploy

**Verify:**
- Message the bot from Telegram. If it responds, token works.

**Revoke:**
- BotFather revokes old token when new one generated for same bot

---

### OpenClaw gateway token

**Generate:**
```bash
openssl rand -hex 32
```

**Configure:**
- Vaultwarden: update "openclaw-gateway-token"
- Coolify: OpenClaw env → `OPENCLAW_GATEWAY_TOKEN` → redeploy
- Any external callers that use the gateway (rare) updated

**Verify:**
- OpenClaw Telegram bot still responds
- Direct API call with new token returns expected response

**Revoke:**
- Automatic — changing env var invalidates old

---

### GitHub Personal Access Token

Used by OpenClaw to read GitHub data.

**Generate:**
- `github.com/settings/tokens` → Generate new token (classic) → Fine-grained
- Scope: read:repo, read:user, minimal
- Name: "raccoonnest-openclaw-YYYY"
- Expiry: 90 days (so you're forced to rotate)

**Configure:**
- Vaultwarden: update "github-pat-openclaw"
- Coolify: OpenClaw env → `GITHUB_PAT` → redeploy

**Verify:**
- Ask OpenClaw via Telegram to list recent issues on a repo. Should succeed.

**Revoke:**
- Delete old token at `github.com/settings/tokens`

---

### ntfy topic

Your ntfy topic name is effectively a shared secret — anyone who knows it can subscribe to your alerts (read-only, but they see your infra events).

**Only rotate if leaked** (accidentally screenshot-shared, committed to public repo, etc.):

**Generate:**
```bash
openssl rand -hex 10
```
Prefix with `tim-raccoonnest-` for readability.

**Configure:**
```bash
echo "tim-raccoonnest-<new-random>" | sudo tee /root/.ntfy-topic
```

**Verify:**
```bash
curl -d "test" "https://ntfy.sh/$(cat /root/.ntfy-topic)"
```
Subscribe to new topic in ntfy phone app.

**Update phone:**
- Unsubscribe old topic
- Subscribe new

**No revocation needed** — old topic just stops being used. If anyone found it, they'll keep receiving notifications until you stop publishing to it (which happened when you updated `/root/.ntfy-topic`).

---

### Coolify admin password

**In Coolify:**
- Profile → Account → Update password

**Vaultwarden:** update "coolify-admin"

**No other systems need updating.**

---

### Vaultwarden admin token

**Generate:**
```bash
openssl rand -base64 48
```

**Configure:**
- Coolify: Vaultwarden env vars → `ADMIN_TOKEN` → redeploy
- Vaultwarden: update "vaultwarden-admin-token"

**Verify:**
- `https://vault.<primary-domain>/admin` → enter new token → loads

---

### Backblaze B2 application key

**Generate:**
- b2 dashboard → App Keys → Add New
- Scope: just the `tim-raccoonnest-backup` bucket, Read+Write, no expiry (we rotate manually)
- Name: "raccoonnest-main-restic-YYYY"

**Configure:**
- Vaultwarden: update "b2-application-key" (keyID + application key)
- On raccoonnest-main:
```bash
sudo vim /root/.restic-env
# update B2_ACCOUNT_ID and B2_ACCOUNT_KEY
sudo chmod 600 /root/.restic-env
```
- Coolify: Vaultwarden env → if Coolify's S3 backup uses the same key, update there too

**Verify:**
- Manually run `sudo /root/scripts/backup.sh` → completes successfully
- `restic snapshots` on B2 → works

**Revoke:**
- B2 dashboard → old key → Delete

---

### Resend API key

**Generate:**
- resend.com → API Keys → Create
- Name: "raccoonnest-sending-YYYY"
- Scope: sending only, domain `<primary-domain>`

**Configure:**
- Vaultwarden: update "resend-api-key"
- Every service using Resend for SMTP:
  - Vaultwarden (`SMTP_PASSWORD`)
  - Cal.com (`EMAIL_SERVER_PASSWORD`)
  - Paperless-ngx (`PAPERLESS_EMAIL_HOST_PASSWORD`)
  - Coolify (Settings → Notifications → Email)
  - Uptime Kuma (Notifications → Email)
  - Forgejo (`MAILER_PASSWD`)
- Redeploy each

**Verify:**
- Send a test email from each service. Arrive at `<your-inbox>`.

**Revoke:**
- resend.com → old key → Revoke

This is annoying because many services use it. Batch all Resend-dependent services together.

---

### Cloudflare API token

**Generate:**
- cloudflare.com → My Profile → API Tokens → Create
- Template: "Edit zone DNS"
- Zone: `<primary-domain>` + `<secondary-domain>`
- Permissions: `Zone:DNS:Edit` only
- TTL: 1 year

**Configure:**
- Vaultwarden: update "cf-api-token"
- Any scripts using it: update from Vaultwarden

**Verify:**
- `curl -X GET "https://api.cloudflare.com/client/v4/zones" -H "Authorization: Bearer $TOKEN"` → returns zones

**Revoke:**
- cloudflare.com → old token → Revoke

---

### CF Access service tokens

Used for programmatic access to `ollama-api.<primary-domain>` (by OpenCode on laptop, by OpenClaw).

**Generate:**
- Zero Trust → Access → Service Auth → Service Tokens → Create
- Name: "ollama-api-token-YYYY"
- Duration: 1 year
- Copy Client ID + Client Secret — shown once

**Configure:**
- Vaultwarden: update "cf-access-ollama-api" (both ID and secret)
- On Cloudflare Access application for `ollama-api.<primary-domain>`: add new service token to allow list (before revoking old)
- OpenCode on laptop: update `CF-Access-Client-Id` and `CF-Access-Client-Secret` in config
- OpenClaw: update env vars → redeploy

**Verify:**
- OpenCode connects to remote Ollama
- OpenClaw can use Ollama fallback

**Revoke:**
- Cloudflare → Service Tokens → old → Revoke
- Remove from Access application allow list

---

### LUKS passphrases

The disk already auto-unlocks via keyfile (not the passphrase), so the passphrase is only used if the keyfile ever fails. Rotating means: add new passphrase, remove old.

**On raccoonnest-main:**
```bash
# For /dev/sda (data drive):
sudo cryptsetup luksAddKey /dev/sda
# Enter existing passphrase (or keyfile), then new passphrase twice

# Verify new works:
sudo cryptsetup luksOpen --test-passphrase /dev/sda
# (will prompt for passphrase; enter new — should succeed silently)

# Remove old passphrase:
sudo cryptsetup luksRemoveKey /dev/sda
# Enter old passphrase

# Update Vaultwarden: "luks-main-data"
# Update paper envelope
```

Same for `/dev/sdb` (backup drive) and raccoonnest-ai-1's data drive.

---

### restic repo passphrase

Only rotate on suspected compromise. Procedure is heavy.

```bash
source /root/.restic-env

# Create new passphrase
NEW_PASS=$(openssl rand -base64 32)
echo "$NEW_PASS" > /tmp/new-restic-pass
chmod 600 /tmp/new-restic-pass

# Add new passphrase to both repos
restic -r /mnt/backup/restic key add --new-password-file /tmp/new-restic-pass
restic -r b2:tim-raccoonnest-backup:/restic key add --new-password-file /tmp/new-restic-pass

# Verify — list keys
restic -r /mnt/backup/restic key list
# Should show two keys now

# Switch RESTIC_PASSWORD_FILE to new
cp /tmp/new-restic-pass /root/.restic-pass
chmod 600 /root/.restic-pass

# Verify access with new passphrase
restic -r /mnt/backup/restic snapshots | head -5

# Remove old key
# Find old key ID in key list output above, then:
restic -r /mnt/backup/restic key remove <old-key-id>
restic -r b2:tim-raccoonnest-backup:/restic key remove <old-key-id>

# Update Vaultwarden: "restic-passphrase"
# Update paper envelope (CRITICAL — this is the key to B2 recovery)
# Re-encrypt the Recovery USBs secrets.env with new value
```

After: the next Recovery USB rebuild picks up the new passphrase.

---

### age keypair

Only rotate on suspected compromise.

```bash
# Generate new
age-keygen -o /tmp/new-age-key.txt
NEW_PUB=$(grep "public key:" /tmp/new-age-key.txt | cut -d: -f2 | tr -d ' ')

# Find everything currently encrypted with old key, decrypt, re-encrypt with new
# Main places: Recovery USB contents, any age-encrypted files in /mnt/data/
# For each:
age -d -i /path/to/old-age-key.txt input.age | age -r "$NEW_PUB" -o input.new.age
mv input.new.age input.age

# Install new private key
sudo mv /tmp/new-age-key.txt /root/age-key.txt
sudo chmod 600 /root/age-key.txt

# Update Vaultwarden: "age-private-key"
# Update paper envelope
# Update backpack USB (refresh VeraCrypt copy)

# Securely delete old private key from everywhere
# (Vaultwarden history, old envelope — shred and replace)
```

---

### Vaultwarden master password

Hardest one because if you mess this up during rotation, you're locked out.

**Prerequisite: have a cold backup before rotating.** Export encrypted JSON to backpack USB [per this runbook](./bitwarden-cold-backup.md). Verify you can import it into a fresh Vaultwarden on a VM if you had to.

**Then:**
- Log into Vaultwarden web vault at `vault.<primary-domain>`
- Settings → Account → Change Master Password
- Enter old, enter new twice
- Save
- All clients (laptop browser, phone, desktop) will prompt for new password on next sync

**Update:**
- Paper copy in sealed envelope
- Memorize new one

Don't update anywhere digital — master password only exists in your head + on paper.

---

## If a secret might have leaked

Don't wait for scheduled rotation. Rotate immediately. Key questions:
- Where did the leak happen? (Screenshot? Log file? Verbal mention?)
- What accounts might have seen it?
- What other secrets might have been near it (in the same context, file, screen)?

If you're not sure how bad: rotate everything that could plausibly have been exposed. Over-rotating is free; under-rotating isn't.

## CHANGELOG

Every rotation gets a CHANGELOG entry so there's an audit trail:

```
## 2026-XX-XX — Secret rotation: <secret name>
- Trigger: scheduled yearly / suspected leak via <X> / other
- Old revoked at source
- Verified working
```

## Related

- [`../50-credentials.md`](../50-credentials.md) — inventory of all secrets and where they live
- [`ongoing-maintenance.md`](./ongoing-maintenance.md) — schedule context
- [`replace-raccoonnest-main.md`](./replace-raccoonnest-main.md) — rotation checklist after total loss
