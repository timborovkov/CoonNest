# Runbook: Replace `raccoonnest-main` (Total Loss)

**Last updated:** 2026-04-18
**Scenario:** `raccoonnest-main` is gone — theft, fire, catastrophic hardware failure, or you're upgrading to new hardware

## High-level

1. Acquire replacement hardware
2. Use Recovery USB to rehydrate
3. Verify all services
4. Rotate secrets (the old box might be in bad hands)

## Step 1: Replacement hardware

Per the P1 shopping list in [`00-architecture.md`](../00-architecture.md):
- Lenovo M720q / M920q / M75q
- Dell OptiPlex 3070-7070 Micro
- HP EliteDesk 800 G4/G5 Mini
- i5 8th gen+, 16+ GB RAM, NVMe + 2.5" SATA bay

Buy used on Okidoki.ee (€100-180). Assemble per [Phase 2 of the plan](../00-architecture.md#phase-2-assemble-hardware):
- Install 2.5" SATA SSD in bay
- Verify RAM
- Close, place where old box was

## Step 2: Rehydrate via Recovery USB

Follow [`recovery-usb-use.md`](./recovery-usb-use.md) end-to-end.

Key steps:
1. Boot from Recovery USB · MAIN
2. Install Ubuntu 24.04 LTS, hostname `raccoonnest-main`, LUKS on data partition
3. Boot fresh Ubuntu
4. Mount USB data partition
5. Get age private key from Vaultwarden / backpack USB / paper
6. Run `sudo ./bootstrap.sh` → pick `main`
7. Bootstrap handles:
   - Package install + hardening
   - Tailscale join (with auth key from secrets)
   - Docker install
   - LUKS data drive setup with existing passphrase
   - Coolify install
   - restic restore from B2 (all `/mnt/data/*`)
   - cron config

Expected duration: 60-120 minutes total.

## Step 3: Post-bootstrap manual steps

### Update router DHCP reservation

New hardware = new MAC. In your router admin:
- Update reservation for `raccoonnest-main` to new MAC → `192.168.1.50`

### Re-register cloudflared

Cloudflare Tunnels tie to a specific machine. Options:
- **Regenerate tunnel** (simpler): Cloudflare Zero Trust → Networks → Tunnels → `raccoonnest-main` → Configure → get new install command → run on new box
- **Reuse existing tunnel** (slightly more fiddly): restore `/etc/cloudflared/` from restic backup, restart cloudflared

Either way, verify tunnel shows "connected" after.

### Verify all services

Coolify UI at `coolify.<primary-domain>`:
- Dashboard loads
- All apps listed
- Click "Redeploy" on each (they may have mismatched image digests)

Public URLs all return:
```bash
for url in <primary-domain> coolify.<primary-domain> vault.<primary-domain> receipts.<primary-domain> git.<primary-domain> calendar-booking.<primary-domain> raccoonnest-main.<primary-domain>; do
    echo -n "$url: "
    curl -sI "https://$url" | head -1
done
```

### Verify Tailscale

```bash
tailscale status
```

`raccoonnest-main` should be online, other devices reachable.

## Step 4: Rotate secrets

**Assume the old box is compromised** (stolen, trashed but disk recoverable, etc.).

Immediately rotate (in rough priority order):

- [ ] **LUKS passphrases** — the old drive might still be decryptable if attacker has the passphrase
- [ ] **Tailscale auth key** — revoke old auth key, generate new
- [ ] **Tailscale device** — deauthorize the "old raccoonnest-main" entry in Tailscale admin, keep only the new one
- [ ] **Coolify admin password**
- [ ] **Vaultwarden admin token**
- [ ] **B2 application key** — generate new, old one gets revoked
- [ ] **restic repository passphrase** — create new restic snapshot with new passphrase after rotation
- [ ] **Cloudflare API tokens** — rotate
- [ ] **OpenAI API key** — rotate (OpenClaw may be exposed)
- [ ] **Resend API key** — rotate
- [ ] **Forgejo access tokens** — all old tokens revoked, regenerate
- [ ] **GitHub SSH keys** (if the old box's SSH was in your `authorized_keys` anywhere)
- [ ] **Service-specific secrets:** Paperless admin, Cal.com admin, Jupyter token, OpenClaw gateway token, Telegram bot token

Update Vaultwarden with new values. Re-encrypt secrets bundle on Recovery USBs (quarterly rebuild — do it now, early).

## Step 5: Alert your setup

- Notify anyone who has `git.<primary-domain>` access — SSH host key changed, they'll get warnings
- Notify clients whose systems whitelist your static IP — still same IP (ISP unchanged), no change there
- Notify friends on Minecraft — same `mc.<primary-domain>`, no change

## Step 6: Postmortem

Document thoroughly in `plan/80-postmortems/YYYY-MM-DD-raccoonnest-main-replacement.md`:
- What happened
- Timeline
- Recovery duration
- What went wrong during recovery (these become bug fixes in bootstrap scripts)
- What worked well
- Secrets rotated

## Step 7: CHANGELOG

```
## 2026-XX-XX — raccoonnest-main replaced
- Hardware: new <model>
- Reason: <why>
- Recovery duration: N hours
- All secrets rotated
```

## Verification

- [ ] SSH works from phone on cellular
- [ ] All public subdomains return expected responses
- [ ] Coolify dashboard green
- [ ] Immich syncs new photos from phone
- [ ] Syncthing reconnects on laptop + phone
- [ ] Vaultwarden accessible with clients still connected
- [ ] Next nightly backup runs successfully
- [ ] Postmortem written + CHANGELOG updated + committed

## Related

- [`recovery-usb-use.md`](./recovery-usb-use.md)
- [`backups-setup.md`](./backups-setup.md)
- [`cloudflare-setup.md`](./cloudflare-setup.md)
