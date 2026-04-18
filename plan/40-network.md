# Network

**Last updated:** 2026-04-18

Single reference for how RaccoonNest is networked. Router, DHCP, ports, Tailscale. Update this file whenever the topology changes.

## Topology

```
                          Internet
                             │
                     ┌───────┴───────┐
                     │               │
                Cloudflare      Business ISP
                (edge)          Static IPv4: ${STATIC_IP}
                     │               │
                     └───────┬───────┘
                             │
                        Home router
                      LAN: 192.168.1.0/24
                      Gateway: 192.168.1.1
                             │
                ┌────────────┼─────────────┬──────────────┐
                │            │             │              │
          raccoonnest-main  ai-1         agent?         laptop/phone
          192.168.1.50  192.168.1.51  192.168.1.52   (DHCP, roams)
             │            │             │
             └── tailnet "${TAILNET}.ts.net" ──┘
                          │
                   ┌──────┴──────┐
                 laptop        phone
                 (anywhere via Tailscale)
```

## Internet service

- **ISP:** business-grade plan with static public IPv4 (see [ADR 003](./70-decisions/003-business-internet-and-static-ip.md))
- **Plan:** 1 Gbps fibre target, no data caps
- **Static IP:** recorded in `raccoonnest-config.json` (gitignored)
- **Router:** ISP-provided OR bring-your-own in bridge mode (document the actual choice here once decided)

> **In my implementation.** Telia Business Internet at 1 Gbps, static IP included, billed to an Estonian OÜ at my home address in Tallinn.

### Static IP uses

- DNS A records for direct-TCP services (Minecraft, Forgejo SSH port forwards)
- Whitelisting at client systems (Azure, AWS, DBs)
- Failover path if Cloudflare Tunnel has issues
- Resilience: RaccoonNest reachable even if Tailscale control plane is down

## Router configuration

### DHCP reservations

| Hostname | MAC (current) | IP | Notes |
|---|---|---|---|
| `raccoonnest-main` | `${MAC}` | `192.168.1.50` | Main server |
| `raccoonnest-ai-1` | `${MAC}` | `192.168.1.51` | AI server |
| `raccoonnest-agent` | `${MAC}` | `192.168.1.52` | Optional OpenClaw box |
| Smart plug A (main) | `${MAC}` | `192.168.1.60` | Shelly Plug S |
| Smart plug B (ai-1) | `${MAC}` | `192.168.1.61` | Shelly Plug S |

MACs update on hardware replacement. Don't commit real MACs to the public repo — keep in private `raccoonnest-config.json`.

### Port forwards (external → internal)

| External port | Protocol | Internal target | Purpose | P-tier |
|---|---|---|---|---|
| 22 | TCP | `192.168.1.50:22` | SSH (gate at UFW + fail2ban) | optional — default is Tailscale-only |
| 2222 | TCP | `192.168.1.50:2222` | Forgejo SSH | P1 |
| 25565 | TCP | `192.168.1.50:25565` | Minecraft (when active) | P3 |
| 80/443 | — | not forwarded | Cloudflare Tunnel handles HTTP/HTTPS | — |

**Intentional:** no HTTP/HTTPS port forwards. All public HTTP goes through Cloudflare Tunnel, so the origin IP isn't exposed.

### Wi-Fi

Separate SSID for guests if possible. Boxes ethernet-only; no Wi-Fi on servers.

## Tailscale (tailnet)

- **Tailnet:** `${TAILNET}.ts.net` — see `raccoonnest-config.json`
- **MagicDNS:** enabled
- **HTTPS certificates:** enabled — lets `*.<tailnet>.ts.net` get real TLS certs
- **Auth:** Google OAuth (or GitHub — stick with whichever you picked)
- **ACLs:** default tailnet ACLs (every node can reach every other). Tighten later if needed.

### Tailscale node inventory

| Node | Device | Purpose | OS |
|---|---|---|---|
| `raccoonnest-main` | Mini PC at home | Infrastructure | Ubuntu 24.04 |
| `raccoonnest-ai-1` | GPU desktop at home | AI compute | Ubuntu 24.04 |
| `raccoonnest-agent` | (optional third box) | OpenClaw isolation | Ubuntu 24.04 |
| `laptop` | Your laptop | Client, SSH origin | macOS/Linux |
| `phone` | Your phone | Immich, Syncthing client, SSH origin | iOS/Android |

### Tailscale SSH

Enabled on all boxes (`tailscale up --ssh`). Means you can SSH from any tailnet node using Tailscale's identity instead of managing SSH keys per device. Still leave OpenSSH running for direct LAN access.

## Cloudflare (DNS + Tunnel + Access)

See runbook: [`60-runbooks/cloudflare-setup.md`](./60-runbooks/cloudflare-setup.md).

### Zones

| Zone | Role |
|---|---|
| `${PRIMARY_DOMAIN}` | Primary — personal site + all subdomains |
| `${SECONDARY_DOMAIN}` | Optional — redirect to primary, catch-all email forwarding |

> **In my implementation.** `PRIMARY_DOMAIN=timb.dev`, `SECONDARY_DOMAIN=borovkov.me`.

### Tunnel

- **Name:** `raccoonnest-main`
- **Connector:** `cloudflared` systemd service on `raccoonnest-main`
- **Public hostnames:** managed via Cloudflare Zero Trust UI; each mapped to `localhost:<port>` on `raccoonnest-main` OR to `http://raccoonnest-ai-1:<port>` via tailnet

### Email Routing

- **`${PRIMARY_DOMAIN}`** — catch-all → `${REAL_INBOX}`
- **`${SECONDARY_DOMAIN}`** — catch-all → `${REAL_INBOX}`
- Destination changeable in 2 clicks in Cloudflare dashboard

> **In my implementation.** Both catch-alls forward to `tim@irmin.co`.

### Redirects (Cloudflare Rules)

- `www.${PRIMARY_DOMAIN}` → `https://${PRIMARY_DOMAIN}${uri}` (301)
- `${SECONDARY_DOMAIN}` → `https://${PRIMARY_DOMAIN}${uri}` (301)
- `www.${SECONDARY_DOMAIN}` → `https://${PRIMARY_DOMAIN}${uri}` (301)

### Access policies

Per-subdomain, see [`60-runbooks/cloudflare-setup.md`](./60-runbooks/cloudflare-setup.md) Part 4.

## Firewall posture

### Per-host UFW

All boxes default deny incoming. Allowed:
- SSH (port 22) — scoped to key auth, fail2ban watching
- Anything on interface `tailscale0` (the tailnet)
- Forgejo SSH (`raccoonnest-main:2222`)
- Minecraft (`raccoonnest-main:25565` when toggled on)

Nothing else reaches the hosts from the public internet — Cloudflare Tunnel presents no listening public port on origin hosts.

### Docker network isolation

- Each Coolify-managed app gets its own Docker network
- OpenClaw is on a **dedicated** network with internal-only rules and `cap_drop: ALL` — see [`60-runbooks/openclaw-setup.md`](./60-runbooks/openclaw-setup.md)

## Egress monitoring

- **vnstat** — per-interface daily/monthly traffic totals
- **Backblaze B2 usage** — weekly check via custom script → ntfy if >80% of plan
- **Unusual egress** — not actively monitored beyond vnstat; if you suspect a compromise, inspect with `iftop` / `nethogs`

## Known DNS records (public, committable)

Here for reference. Real records live in Cloudflare's UI; use `dig` to verify.

### `${PRIMARY_DOMAIN}`

| Type | Name | Value | Proxied |
|---|---|---|---|
| A | `@` | `${STATIC_IP}` | yes |
| A | `www` | `${STATIC_IP}` | yes (for redirect rule to intercept) |
| A | `mc` | `${STATIC_IP}` | **no** (direct TCP for Minecraft) |
| CNAME | `*` (tunnel hostnames) | auto-managed by cloudflared | yes |
| TXT | `@` | `v=spf1 include:_spf.mx.cloudflare.net include:amazonses.com ~all` | n/a |
| TXT | `_dmarc` | `v=DMARC1; p=quarantine; rua=mailto:${REAL_INBOX};` | n/a |
| MX | `@` | (Cloudflare Email Routing MX, auto) | n/a |
| CNAME | `resend._domainkey` | (Resend DKIM value) | n/a |

### `${SECONDARY_DOMAIN}`

| Type | Name | Value | Proxied |
|---|---|---|---|
| A | `@` | `${STATIC_IP}` | yes (for redirect rule) |
| A | `www` | `${STATIC_IP}` | yes |
| MX | `@` | (Cloudflare Email Routing MX, auto) | n/a |
| TXT | `@` | `v=spf1 include:_spf.mx.cloudflare.net ~all` | n/a |
| TXT | `_dmarc` | `v=DMARC1; p=quarantine; rua=mailto:${REAL_INBOX};` | n/a |

## Fallback path (P3)

- **4G/5G USB dongle** + PAYG SIM in a drawer
- Use case: primary ISP down for >1 hour
- Plugs into `raccoonnest-main` USB, provides IP via `usb0`
- Manual activation; router config separate (ISP-side still tries to recover)
- Domain traffic via Tailscale still works if Tailscale control plane reachable via 4G

## Known-unknowns

- **Router firmware auto-updates** — verify your router updates on its own, or set a reminder to check
- **IPv6** — document if/when enabled
- **Wi-Fi guest network** — document SSID + VLAN isolation if configured

## Related

- [`60-runbooks/cloudflare-setup.md`](./60-runbooks/cloudflare-setup.md)
- [`60-runbooks/full-setup-main.md`](./60-runbooks/full-setup-main.md)
- [`60-runbooks/ups-smartplug-setup.md`](./60-runbooks/ups-smartplug-setup.md)
- [`30-services/ports.md`](./30-services/ports.md)
