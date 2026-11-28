# Runbook: Replace `raccoonnest-main` (Total Loss)

**Last updated:** 2026-04-18
**Scenario:** `raccoonnest-main` is gone — theft, fire, catastrophic hardware failure, or you're upgrading to new hardware

## High-level

1. Acquire replacement hardware
2. Use Recovery USB to rehydrate
3. Verify all services
4. Rotate secrets (the old box might be in bad hands)

## Step 1: Replacement hardware

Use the [main host hardware notes](../10-hardware/raccoonnest-main.md) as a starting point:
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
   - Tailscale enrollment when prompted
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

### Restore access and services

1. Confirm the new node has the main host tag and expected name. Revoke the old node if it was lost or stolen.
2. Recreate the private listeners and verify Coolify at `http://raccoonnest-main.<tailnet>.ts.net:8000`. Restore or redeploy each application, then test the private URLs listed in the [port registry](../30-services/ports.md).
3. If public sites were configured, reconnect the existing public tunnel and verify the site and booking routes from outside the tailnet. Follow [public ingress setup](cloudflare-setup.md).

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

- If Forgejo’s SSH host key changed, send verified new fingerprints to collaborators.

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
