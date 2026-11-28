# Scripts

Operational scripts for RaccoonNest. Designed to be run on the boxes, not your laptop (with exceptions noted).

## Overview

| Script | Runs on | Invoked by | Purpose |
|---|---|---|---|
| `bootstrap.sh` | fresh recovery target | you, manually from recovery USB | Dispatcher: detects box, decrypts config, calls sub-script |
| `bootstrap-main.sh` | fresh `raccoonnest-main` | `bootstrap.sh` | Provisions main box from scratch |
| `bootstrap-ai.sh` | fresh `raccoonnest-ai-N` | `bootstrap.sh` | Provisions any AI box (handles NVIDIA stack) |
| `backup.sh` | `raccoonnest-main` | cron (03:00 nightly) | Postgres dumps → rsync from ai-1 → restic local + B2 → retention |
| `test-restore.sh` | `raccoonnest-main` | cron quarterly + manual | Verifies restore actually works (local + B2 + integrity) |
| `backup-status.sh` | `raccoonnest-main` | manual + quarterly | Snapshot count vs policy; repo sizes; free space |
| `power.sh` | `raccoonnest-main` | you, via SSH | Smart-plug remote power control |
| `disk-alert.sh` | `raccoonnest-main` + `raccoonnest-ai-1` | cron hourly | Ntfy alert if any mount >85% |
| `status.sh` | any box | you, via SSH | One-screen health overview |
| `generate-banner.sh` | laptop (or any) | you | Regenerate figlet RaccoonNest title |

## Running these scripts

All require `bash`, most require `sudo` (they modify system state or read root-owned files).

### Prerequisites per script

`bootstrap*.sh`:
- fresh Ubuntu 24.04 LTS with sudo-capable user
- age CLI (installed by the dispatcher if missing)
- `raccoonnest-config.json.age` and `secrets.env.age` in the working directory
- age private key path (prompted)

`backup.sh`, `test-restore.sh`:
- `/root/.restic-env` with B2 creds
- `/root/.restic-pass` with restic passphrase
- `/root/.ntfy-topic` with ntfy topic
- restic repos initialized (local + B2)
- service directories exist under `/mnt/data/`

`power.sh`:
- Shelly Plug S devices on LAN, local API enabled (no cloud)
- Plug IPs set via env vars `SHELLY_MAIN` and `SHELLY_AI_1` (defaults: `.60` / `.61`)
- Plugs DHCP-reserved so IPs stay stable

`disk-alert.sh`:
- `/root/.ntfy-topic` exists

`status.sh`:
- Works anywhere; better output with `docker`, `nvidia-smi`, `sensors`, `ollama` installed

`generate-banner.sh`:
- `figlet` installed (`sudo apt install figlet`)

## Installation on a box

```bash
mkdir -p /root/scripts
cp scripts/backup.sh /root/scripts/
cp scripts/test-restore.sh /root/scripts/
cp scripts/power.sh /root/scripts/
cp scripts/disk-alert.sh /root/scripts/
cp scripts/status.sh /root/scripts/
chmod +x /root/scripts/*.sh
```

Or let `bootstrap-main.sh` install them from `/tmp/raccoonnest-repo/scripts/` as part of provisioning.

## Scheduling (cron)

After `backup.sh` is installed, crontab:
```
# RaccoonNest nightly backup
0 3 * * * /root/scripts/backup.sh

# Disk usage hourly
0 * * * * /root/scripts/disk-alert.sh 2>/dev/null

# Weekly restore integrity check (lighter than quarterly full test)
0 5 * * 0 /root/scripts/test-restore.sh 2>/dev/null

# Docker cleanup weekly
0 4 * * 0 docker system prune -af --volumes > /var/log/docker-prune.log 2>&1

# Journal trim
0 6 * * * journalctl --vacuum-time=14d > /dev/null
```

## Development / testing

Each script has comments at the top describing args and preconditions. All are `set -euo pipefail` so failures stop execution rather than cascade.

To dry-run locally:
- `status.sh` is safe to run anywhere
- `power.sh status` is read-only
- The others touch real system state and should only run on the right box

## Related

- [`plan/60-runbooks/`](../../plan/60-runbooks/) — runbooks reference these scripts
- [`plan/40-network.md`](../../plan/40-network.md) — network context for `power.sh`
- [`plan/30-services/ports.md`](../../plan/30-services/ports.md) — port context for `status.sh` checks
