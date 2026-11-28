# Runbook: Box Unreachable — Triage

**Last updated:** 2026-04-18
**When to use:** Uptime Kuma alerts that `raccoonnest-main` or `raccoonnest-ai-1` is down. Or you try to SSH in and it fails.

## Triage tree

### Step 1: What does Uptime Kuma say?

Check Uptime Kuma at `https://raccoonnest-main.<tailnet>.ts.net:8091` if main is reachable.

If all monitors are red for one box: that box is down.
If some monitors red but box pings: specific services are broken (not the box itself).

### Step 2: Can you ping?

From your laptop on Tailscale:
```bash
ping -c 3 raccoonnest-main
# or
ping -c 3 raccoonnest-ai-1
```

**If ping succeeds:** box is up, network is fine. Services are failing. Skip to "Service-level troubleshooting."

**If ping fails:** box might be down, OR Tailscale auth might be broken, OR network issue.

Try LAN IP directly (if you're at home): `ping 192.168.1.50`.

### Step 3: Can you SSH?

```bash
ssh tim@raccoonnest-main
```

**If SSH works:** box is up; Tailscale might be glitched but SSH server is fine. See "Box works, services broken."

**If SSH fails:** check the error:
- `ssh: Could not resolve hostname`: MagicDNS broken. Try Tailscale IP directly.
- `No route to host`: network issue (either Tailscale control plane, or box network interface is down).
- `Connection refused`: box up but SSH daemon is down. Rare.
- `Permission denied`: unexpected, indicates keys or config issue.
- Timeout: box might be off, or firewall misconfigured.

### Step 4: Check Tailscale

On the unreachable box (if you have physical access) or on the "alive" box:
```bash
# From raccoonnest-main if troubleshooting ai-1:
tailscale ping raccoonnest-ai-1
tailscale status | grep raccoonnest-ai-1
```

If status shows "offline": the box hasn't checked in recently. Box is likely down or networkless.

### Step 5: Power-cycle via smart plug (P3)

If you have smart plugs:
```bash
# From raccoonnest-main, cycling ai-1:
sudo /root/scripts/power.sh ai-1-cycle

# From laptop via SSH to main:
ssh tim@raccoonnest-main "sudo /root/scripts/power.sh ai-1-cycle"
```

Wait 2 minutes. Try SSH again.

**If you're cycling the main box itself** (smart plug A):
- You can't do this from SSH to main (obviously — it'll kill your session)
- Tailscale control plane doesn't give you direct smart plug access
- Either: physical access (someone home) OR SSH to ai-1, cycle plug A from there (if a script is on ai-1), OR Shelly's cloud API if enabled (we intentionally disabled it for privacy — accept the tradeoff)

Option: enable Shelly cloud for `main`'s plug only, specifically for this break-glass case. Documented risk.

### Step 6: Physical check (if you're home)

Monitor + keyboard on the box:
- Power LED on?
- Blue screen / kernel panic on display?
- Stuck at LUKS prompt? (auto-unlock failed)
  - Manually enter LUKS passphrase from Vaultwarden
  - Debug keyfile issue after boot
- Stuck at boot menu?
  - Drive might have failed. Swap to backup drive + restore.

### Step 7: Box works, services broken

SSH works, but one or more Coolify services are broken.

```bash
# On raccoonnest-main:
docker ps  # what's running
docker ps -a  # including stopped

docker logs <container-name>  # see recent logs
```

Common fixes:
- **Container crashed:** `docker start <container>`. Check logs for root cause before restarting blindly.
- **Out of disk:** `df -h /mnt/data`. If full: delete old restic local copies, old container images (`docker system prune -af`).
- **Memory pressure:** `free -h`. Something is hogging. `docker stats --no-stream` to see per-container.
- **Coolify UI unreachable but containers running:** `docker restart coolify`.

### Step 8: Remote if nothing else works

You're on another continent, box hasn't responded to anything. Options:
1. Ask someone at home to physically check / reboot
2. Smart plug cycle (if configured and reachable)
3. Wait — accept the downtime for now. Everything will be there when box comes back.

Worst case: box stays down until you're home. This is why backups and the "rehydrate from scratch" capability matter — you can stand up replacement hardware remotely by shipping to your location if truly needed.

## After recovery

Whatever fixed it, write it up in `plan/80-postmortems/YYYY-MM-DD-<summary>.md` per [`doc-discipline.md`](./doc-discipline.md).

If you found a new failure mode, add an Uptime Kuma check for it.

## Preventive measures

- [ ] UPS installed (P3) — mitigates power flap issues
- [ ] Smart plugs (P3) — remote cycling
- [ ] AC Power Recovery: Always On — auto-boot after power loss
- [ ] Second box alive when first fails (coolify-managed apps can be temporarily moved)
- [ ] 4G/5G fallback internet (P3) — mitigates ISP outage

## Related

- [`ups-smartplug-setup.md`](./ups-smartplug-setup.md) — P3
- [`replace-raccoonnest-main.md`](./replace-raccoonnest-main.md) — hardware loss
- [`replace-raccoonnest-ai.md`](./replace-raccoonnest-ai.md) — hardware loss
