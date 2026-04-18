# Runbook: Ongoing Maintenance

**Last updated:** 2026-04-18

Central reference for everything that needs to happen after RaccoonNest is built. Most is automated; this runbook tells you which bits aren't.

## The `maintenance.sh` script

Weekly cron, runs Sunday 06:00. Does everything that can be automated.

Script sketch: [`../../examples/scripts/maintenance.sh`](../../examples/scripts/maintenance.sh)

What it does:
1. Prunes old Docker images + volumes (`docker system prune -af`)
2. Trims systemd journal to 14 days
3. Runs `apt autoremove` if any packages accumulating
4. Ollama: compares pulled models against your canonical list in `raccoonnest-config.json`, pulls updates, removes retired ones
5. Checks B2 bucket usage, warns via ntfy if >80% of your capacity budget
6. Checks Cloudflare DNS against a committed baseline, warns on drift
7. Refreshes `fwupdmgr` and logs any firmware updates available
8. Generates a weekly summary report at `/var/log/raccoonnest-maintenance-YYYY-MM-DD.log`

## Quarterly checklist (manual)

Set a recurring calendar reminder for the **1st of Jan / Apr / Jul / Oct**.

Block a 2-3 hour afternoon. In order:

### 1. Full restore test (30 min)
```bash
sudo /root/scripts/backup-status.sh    # quick: are retentions enforced?
sudo /root/scripts/test-restore.sh     # heavier: does restore actually work?
```
Runbooks: [`backup-retention.md`](./backup-retention.md), [`test-restore.md`](./test-restore.md)

Should report PASS for local + B2 + integrity. If not, investigate before anything else.

### 2. Rebuild Recovery USBs (45 min)
Runbook: [`recovery-usb-rebuild.md`](./recovery-usb-rebuild.md)

Both sticks get fresh repo snapshot + freshly encrypted `secrets.env` and `raccoonnest-config.json`.

### 3. Refresh Vaultwarden cold backup (10 min)
Runbook: [`bitwarden-cold-backup.md`](./bitwarden-cold-backup.md)

Export encrypted JSON from Vaultwarden → copy to backpack VeraCrypt USB.

### 4. Refresh sealed envelope (10 min)
Runbook: [`succession.md`](./succession.md)

Print a new envelope letter with current credentials. Replace old envelope. Old one → shred.

### 5. Refresh Aegis/Raivo encrypted TOTP backup (5 min)

In your TOTP app: Settings → Backup → Export encrypted → save to backpack VeraCrypt USB with filename `aegis-YYYY-MM-DD.backup` (or `raivo-YYYY-MM-DD.json`). Keep last 4 copies.

### 6. Guest access review (10 min)
Open [`../50-credentials.md`](../50-credentials.md). For each guest access entry:
- Still needed? If not, revoke per [`../35-guest-access/README.md`](../35-guest-access/README.md).
- Token nearing expiry? Rotate.

### 7. Hardware inventory tidy (5 min)
Open [`../10-hardware/raccoonnest-main.md`](../10-hardware/raccoonnest-main.md) and `raccoonnest-ai-1.md`.
- Anything changed? (added RAM, swapped drive, replaced UPS battery, etc.)
- Update the relevant fields. Commit.

### 8. Monitoring review (10 min)
- Uptime Kuma → look for monitors with >5% downtime in the past quarter that aren't real outages → probably flapping. Adjust thresholds or retry counts.
- Beszel → look at per-box trends. Any disk filling up steadily? Memory pressure increasing? Plan accordingly.

### 9. Security review (10 min)
- Check last Trivy weekly scan results: `cat /var/log/trivy-scan.log | tail -50`. Any HIGH/CRITICAL CVEs in running containers? Update them.
- Check last Lynis monthly: `ls /var/log/lynis-*` → open most recent. Look at the Hardening Index. Any new warnings?

### 10. Ollama model hygiene (15 min)
```bash
ollama list
```
- Any old models you don't use? `ollama rm <model>`
- Any models you meant to try but haven't? Pull them now or remove from the to-try list
- Update the canonical model list in `raccoonnest-config.json` if it's drifted

### 11. Commit + CHANGELOG (5 min)
```bash
cd ~/runbook
vim CHANGELOG.md
```
Add an entry:
```
## 2026-XX-XX — Quarterly maintenance
- Restore test: PASS / FAIL details
- Recovery USBs rebuilt
- Cold backups refreshed
- Envelope refreshed
- Guest access reviewed, X revoked
- Monitoring adjustments: ...
- Ollama models: ...
```
Commit, push.

## Yearly checklist

Once per year, in January:

### 1. Major secret rotation (2-3h)
Runbook: [`secret-rotation.md`](./secret-rotation.md)

Rotate all yearly-cadence secrets at once: API keys, access tokens, admin passwords. Batching reduces cognitive load.

### 2. Trezor seed recovery drill (30 min)
Runbook: [`crypto-wallet-safety.md`](./crypto-wallet-safety.md) Step 9

Verify the seed on paper still works without actually wiping your device. Use Trezor Suite's "Check Recovery Seed" feature.

### 3. Hardware maintenance (30-90 min) — April
- Open both boxes, vacuum / compressed-air the dust
- Check fan function (no dead fans, no grinding)
- Replace UPS batteries if apcupsd reports aging (usually year 3-5)
- Update hardware docs

### 4. Domain & billing review (20 min) — December
- Namecheap: which domains renew this coming year? Verify auto-renew on.
- B2: review usage trend vs plan. Any unused buckets to delete?
- Resend, OpenAI: review past-year spend vs plan.

### 5. Major version reviews — as they come
- Ubuntu: if a new LTS is out (24.04 → 26.04 in Apr 2026), plan migration. Do-release-upgrade is supported but test on a VM first.
- Coolify major: read release notes. Snapshot with Coolify's own backup first.
- Forgejo major: same.

## Ad-hoc triggers

- **Any ntfy alert fires** → [`box-down.md`](./box-down.md) or relevant service runbook
- **Want to deploy new service** → [`add-new-service.md`](./add-new-service.md)
- **New subdomain** → [`add-new-subdomain.md`](./add-new-subdomain.md)
- **New OpenClaw skill** → vet with Skill Scanner → add to `openclaw-skills.md`
- **New guest access** → [`35-guest-access/README.md`](../35-guest-access/README.md)
- **GPU upgrade** → [`swap-gpu.md`](./swap-gpu.md)
- **Suspected compromise** → rotate immediately per [`secret-rotation.md`](./secret-rotation.md), postmortem per [`doc-discipline.md`](./doc-discipline.md)

## Tracking

Each quarterly run produces a CHANGELOG entry. Over time you'll accumulate:
- Historical record of maintenance cadence (did you actually do it each quarter?)
- Patterns (same flapping monitor showing up each quarter? Time for permanent fix)
- Yearly-over-year hardware aging trends

## Related

- [`test-restore.md`](./test-restore.md)
- [`secret-rotation.md`](./secret-rotation.md)
- [`recovery-usb-rebuild.md`](./recovery-usb-rebuild.md)
- [`succession.md`](./succession.md)
