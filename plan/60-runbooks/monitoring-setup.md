# Runbook: Monitoring Setup

**Last updated:** 2026-04-18
**Time:** 1-2 hours
**Prerequisites:** Coolify operational, Cloudflare Tunnel up, Resend + ntfy configured

## Stack overview

| Tool | Layer | Access |
|---|---|---|
| Beszel | System metrics (CPU/RAM/disk/net, GPU on AI-1) | Tailnet-only |
| Uptime Kuma | HTTP/ping/port/cert checks | Tailnet-only; public status pages optional |
| Dozzle | Live container log stream | Tailnet-only |
| Scrutiny | S.M.A.R.T. disk health | Tailnet-only |
| vnstat | Bandwidth accounting | CLI on each box |
| Trivy | Weekly container CVE scan | CLI + ntfy |
| Lynis | Monthly host audit | CLI + ntfy |
| ntfy.sh | Push notifications | Phone app |
| Resend | Email alerts | Inbox |

## Step 1: Beszel

Coolify → New → Application → One-click templates → Beszel.

- Deploy to: `raccoonnest-main`, port 8090
- Domain: `metrics.raccoonnest-main.<tailnet>.ts.net` (Tailscale MagicDNS cert)
- Volume: `/mnt/data/coolify/beszel` → `/beszel_data`

First access → create admin → save to Vaultwarden.

Install Beszel agent on `raccoonnest-main` itself:
```bash
# Beszel UI will show you the install command with a token
curl -sL https://get.beszel.dev/agent.sh | sudo bash -s -- --key <agent-key-from-ui>
```

When `raccoonnest-ai-1` comes online (P2), repeat the agent install there. GPU metrics collected automatically if NVIDIA Container Toolkit is installed.

## Step 2: Uptime Kuma

Coolify → New → Uptime Kuma template.
- Port 8091
- Domain: `uptime.raccoonnest-main.<tailnet>.ts.net`
- Volume: `/mnt/data/coolify/uptime` → `/app/data`

First access → create admin.

### P1 monitors (RaccoonNest group)

| Monitor | Type | Interval |
|---|---|---|
| `raccoonnest-main` ping | Ping via tailnet | 60s |
| `raccoonnest-main` disk >85% | Push (from cron) | 1h |
| Coolify | HTTP `coolify.<primary-domain>` 200 | 5min |
| Vaultwarden | HTTP `vault.<primary-domain>` 200 | 5min |
| Paperless | HTTP `receipts.<primary-domain>` 200 | 5min |
| Cal.com | HTTP `calendar-booking.<primary-domain>` 200 | 5min |
| Forgejo | HTTP `git.<primary-domain>` 200 | 5min |
| Next.js site | HTTP `<primary-domain>` 200 | 5min |
| Status page (main) | HTTP `raccoonnest-main.<primary-domain>` 200 | 5min |
| Cert expiry | Cert monitor for each public subdomain | 24h, alert <30d |
| Public IP | HTTP `ifconfig.me` reachable | 5min |

### P2 monitors added later

| Monitor | Type | Interval |
|---|---|---|
| `raccoonnest-ai-1` ping | Ping | 60s |
| `raccoonnest-ai-1` GPU temp >80°C | Push from cron | 5min |
| Ollama API | HTTP `ollama-api.<primary-domain>/api/tags` with bearer | 5min |
| Open WebUI | HTTP `ollama-chat.<primary-domain>` 200 | 5min |

### Notifications

Uptime Kuma → Settings → Notifications → Add:
- **ntfy webhook** for Push priority
- **Resend SMTP** for Email priority (use for cert expiry, not flapping)

Assign notifications per-monitor.

## Step 3: Dozzle

Coolify → new Docker service.

```yaml
services:
  dozzle:
    image: amir20/dozzle:latest
    container_name: dozzle
    ports: ["8092:8080"]
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock:ro
    environment:
      - DOZZLE_NO_ANALYTICS=true
      - DOZZLE_AUTH_PROVIDER=simple
      - DOZZLE_USERNAME=tim
      - DOZZLE_PASSWORD=<hash-from-dozzle-generate>
    restart: unless-stopped
```

Generate password hash:
```bash
docker run --rm amir20/dozzle generate tim --password 'YOUR_PASSWORD'
```

Domain: `logs.raccoonnest-main.<tailnet>.ts.net`.

For multi-host logs (AI-1 too), deploy Dozzle Agent on AI-1 and add as remote host in Dozzle config.

## Step 4: Scrutiny

```yaml
services:
  scrutiny:
    image: ghcr.io/analogj/scrutiny:master-omnibus
    container_name: scrutiny
    cap_add: [SYS_RAWIO, SYS_ADMIN]
    ports: ["8093:8080"]
    volumes:
      - /run/udev:/run/udev:ro
      - /mnt/data/coolify/scrutiny/config:/opt/scrutiny/config
      - /mnt/data/coolify/scrutiny/influxdb:/opt/scrutiny/influxdb
    devices:
      - /dev/nvme0n1
      - /dev/sda
      - /dev/sdb
    restart: unless-stopped
```

Domain: `disks.raccoonnest-main.<tailnet>.ts.net`.

Scrutiny collects S.M.A.R.T. daily, warns on failing predictors (bad sectors, reallocated sectors, temperature).

Configure webhook to ntfy in Scrutiny settings.

## Step 5: Disk-usage push monitors

Cron on `raccoonnest-main`:
```bash
sudo vim /root/scripts/disk-alert.sh
```

```bash
#!/bin/bash
THRESHOLD=85
NTFY="https://ntfy.sh/$(cat /root/.ntfy-topic)"
for mount in / /mnt/data /mnt/backup; do
    USE=$(df -h "$mount" | awk 'NR==2 {print int($5)}')
    if [ "$USE" -gt "$THRESHOLD" ]; then
        curl -s -d "Disk $mount at ${USE}% on $(hostname)" "$NTFY"
    fi
done
```

```bash
sudo chmod +x /root/scripts/disk-alert.sh
sudo crontab -e
# Add:
0 * * * * /root/scripts/disk-alert.sh
```

Same script on `raccoonnest-ai-1` when it's online.

## Step 6: GPU temp alert (AI-1, P2)

On `raccoonnest-ai-1`:
```bash
sudo vim /root/scripts/gpu-alert.sh
```

```bash
#!/bin/bash
THRESHOLD=80
NTFY="https://ntfy.sh/$(cat /root/.ntfy-topic)"
TEMP=$(nvidia-smi --query-gpu=temperature.gpu --format=csv,noheader,nounits | head -1)
if [ "$TEMP" -gt "$THRESHOLD" ]; then
    curl -s -d "GPU temp ${TEMP}C on raccoonnest-ai-1" "$NTFY"
fi
```

Cron every 5 min.

## Step 7: Trivy weekly CVE scan

```bash
sudo apt install -y trivy
sudo vim /root/scripts/trivy-scan.sh
```

```bash
#!/bin/bash
NTFY="https://ntfy.sh/$(cat /root/.ntfy-topic)"
LOG="/var/log/trivy-scan.log"
echo "=== $(date) ===" >> "$LOG"
HIGH_CVES=0
for img in $(docker ps --format '{{.Image}}' | sort -u); do
    RESULTS=$(trivy image --severity HIGH,CRITICAL --no-progress --quiet "$img" 2>/dev/null)
    if echo "$RESULTS" | grep -qE 'HIGH|CRITICAL'; then
        echo "$img has HIGH/CRITICAL CVEs" >> "$LOG"
        HIGH_CVES=$((HIGH_CVES+1))
    fi
done
if [ "$HIGH_CVES" -gt 0 ]; then
    curl -s -d "Trivy found HIGH/CRITICAL CVEs in $HIGH_CVES images — check /var/log/trivy-scan.log" "$NTFY"
fi
```

Cron:
```
0 5 * * 0 /root/scripts/trivy-scan.sh
```

## Step 8: Lynis monthly audit

```bash
sudo apt install -y lynis
sudo vim /root/scripts/lynis-audit.sh
```

```bash
#!/bin/bash
NTFY="https://ntfy.sh/$(cat /root/.ntfy-topic)"
REPORT="/var/log/lynis-$(date +%Y%m).log"
sudo lynis audit system --quick --logfile "$REPORT" --no-colors >/dev/null 2>&1
SCORE=$(grep "Hardening index" "$REPORT" | awk '{print $NF}' | tr -d '[]')
curl -s -d "Lynis $(date +%Y-%m) hardening index: $SCORE" "$NTFY"
```

Cron:
```
0 6 1 * * /root/scripts/lynis-audit.sh
```

## Step 9: Resend email fallback for critical alerts

For things that must not be missed (backup failures, cert expiry, LUKS auto-unlock failure), also send email via Resend alongside ntfy:

In the relevant scripts, after the ntfy curl, add:
```bash
curl -X POST "https://api.resend.com/emails" \
    -H "Authorization: Bearer $(cat /root/.resend-key)" \
    -H "Content-Type: application/json" \
    -d "{\"from\":\"alerts@<primary-domain>\",\"to\":\"<your-inbox>\",\"subject\":\"RaccoonNest alert\",\"text\":\"$MESSAGE\"}"
```

Store Resend API key at `/root/.resend-key` (mode 600).

## Verification

- [ ] Beszel shows metrics for `raccoonnest-main` (graphs updating)
- [ ] Uptime Kuma monitors all green
- [ ] ntfy push arrives on phone from test alert
- [ ] Resend email arrives from test alert
- [ ] Dozzle shows live logs
- [ ] Scrutiny shows both disks green
- [ ] Trivy cron scheduled
- [ ] Lynis cron scheduled

## Related

- [`backups-setup.md`](./backups-setup.md)
- [`client-monitoring-setup.md`](./client-monitoring-setup.md) — per-client monitoring added later
