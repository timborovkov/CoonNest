# Runbook: Vaultwarden (Self-Hosted Bitwarden Server)

**Last updated:** 2026-04-18
**Time:** 30 min
**Prerequisites:** Coolify + Cloudflare Tunnel operational, Resend API key available

## Why Vaultwarden

- Bitwarden-compatible server, Rust, ~30 MB RAM, SQLite
- All Bitwarden clients work against it
- Self-hosted = no SaaS subscription, full control
- Clients cache vault locally → you can read passwords offline for 30+ days even if server is down

## Step 1: Deploy via Coolify

1. Coolify → New → Application → **One-click templates** → search "Vaultwarden"
2. Deploy to: `raccoonnest-main`
3. Domain: `vault.<primary-domain>` (Coolify auto-adds TLS via Cloudflare Tunnel)
4. Port mapping: container port 80 → host port **8100** (per port registry)
5. Volumes:
   - `/mnt/data/vaultwarden` → `/data` (persistent vault data)
6. Environment variables (set via Coolify's env vars panel):
   ```
   DOMAIN=https://vault.<primary-domain>
   SIGNUPS_ALLOWED=false
   INVITATIONS_ALLOWED=false
   ADMIN_TOKEN=<generate with: openssl rand -base64 48>
   SMTP_HOST=smtp.resend.com
   SMTP_PORT=587
   SMTP_SECURITY=starttls
   SMTP_FROM=vault@<primary-domain>
   SMTP_USERNAME=resend
   SMTP_PASSWORD=<your Resend API key>
   SMTP_FROM_NAME=RaccoonNest Vault
   PUSH_ENABLED=true
   PUSH_INSTALLATION_ID=<from bitwarden.com/host>
   PUSH_INSTALLATION_KEY=<from bitwarden.com/host>
   ```

**Push notifications:** get `PUSH_INSTALLATION_ID` and `PUSH_INSTALLATION_KEY` from `bitwarden.com/host` (free one-time registration). These enable real-time sync push to mobile clients without polling.

Save `ADMIN_TOKEN` in Vaultwarden itself later (chicken-and-egg: store on paper until vault is up).

7. Deploy. Wait for container to start.

## Step 2: Cloudflare Tunnel hostname

In Cloudflare → Zero Trust → Networks → Tunnels → `raccoonnest-main` → Public Hostname:
- Subdomain: `vault`
- Domain: `<primary-domain>`
- Type: HTTP
- URL: `localhost:8100`

Add Cloudflare Access application for `vault.<primary-domain>`:
- Policy: email allowlist → `<your-inbox>`
- Session duration: 24h

## Step 3: First access + create your account

1. Visit `https://vault.<primary-domain>`
2. Clear Cloudflare Access (email OTP)
3. Reach Vaultwarden UI
4. **Create Account** → strong master password (print on paper + memorize)
5. Verify via email (Resend delivers to `<your-inbox>`)

## Step 4: Disable signups

After your account is created:
```bash
# Already set in env: SIGNUPS_ALLOWED=false
# But confirm via admin panel:
# Visit https://vault.<primary-domain>/admin
# Enter ADMIN_TOKEN
# Settings → General → Signups Allowed: false
```

This prevents anyone else from registering.

## Step 5: Install Bitwarden clients

All official Bitwarden clients work. Point them at `https://vault.<primary-domain>`:

- **iOS/Android:** Bitwarden app → Settings (gear) → Self-hosted environment → Server URL → `https://vault.<primary-domain>` → Save. Log in.
- **Chrome/Firefox/Safari:** install Bitwarden extension → gear icon → Self-hosted environment → same URL → Log in.
- **Desktop macOS/Windows/Linux:** Bitwarden app → Settings → Self-hosted → same URL → Log in.
- **CLI:** `bw config server https://vault.<primary-domain>` then `bw login <your-inbox>`.

## Step 6: Enable 2FA on your account

In Vaultwarden web vault:
1. Settings → Two-step Login
2. Enable **Authenticator App** (TOTP) → scan with Aegis/Raivo
3. Save backup codes on paper → sealed envelope
4. Optionally enable **YubiKey OTP** as second factor (if you have YubiKeys)

## Step 7: Migrate from Chrome/Apple Keychain

See runbook: [`bitwarden-migration.md`](./bitwarden-migration.md).

## Step 8: Emergency access (break-glass)

Vaultwarden supports a recovery feature where a trusted contact can request access after a waiting period.

Settings → Emergency Access → Invite → designate a trusted person → they accept → set wait time (e.g. 7 days). If you become incapacitated, they can trigger the waiting period and eventually gain access.

Do this once you have a trusted person set up. Documented in [`succession.md`](./succession.md).

## Step 9: Cold backup procedure

Quarterly — see [`bitwarden-cold-backup.md`](./bitwarden-cold-backup.md).

## Verification

- [ ] `https://vault.<primary-domain>` loads, shows Vaultwarden UI behind CF Access
- [ ] Account created, master password recorded on paper in sealed envelope
- [ ] Email verification works (Resend is delivering)
- [ ] 2FA enabled, backup codes printed
- [ ] Bitwarden extension on laptop connects, can read/write
- [ ] Mobile app connects, auto-fill works
- [ ] Vaultwarden admin panel accessible with `ADMIN_TOKEN`
- [ ] `/mnt/data/vaultwarden` is being backed up by restic under `app-data` tag
- [ ] Signups disabled

## Maintenance

- **Monthly:** Watchtower updates the image automatically. Verify it's current: `docker inspect vaultwarden | grep Image`
- **Quarterly:** Cold backup procedure
- **Yearly:** rotate `ADMIN_TOKEN`

## Troubleshooting

**Can't register:** `SIGNUPS_ALLOWED=true` in env? Set `true`, register, set back to `false`, restart container.

**Email verification not arriving:** check SMTP credentials (Resend API key). Test from admin panel → Diagnostics → Send test email.

**Admin panel 404:** `ADMIN_TOKEN` env var not set. Set it, restart container.

**Push notifications not working:** verify `PUSH_INSTALLATION_ID`/`KEY` are correct. Test in mobile app → Settings → Sync.

## Related

- [`bitwarden-migration.md`](./bitwarden-migration.md) — moving passwords from Chrome/Keychain
- [`bitwarden-cold-backup.md`](./bitwarden-cold-backup.md) — quarterly cold backup
- [`succession.md`](./succession.md) — emergency access configuration
