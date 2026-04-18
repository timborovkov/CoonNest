# RaccoonNest

```
             %@                                          @%@            
           %%%%%%%%                                  @%%%%%%%           
          %%%%%%%%%%%@                             %%%%%%%%%%%          
          %%%#:.*%%%%%%@   %%%%%%%%%%%%%%%%%@    %%%%%%#-.+%%%@         
          %%%+    +%%%%%%#+-....        ....:=*%%%%%%#.   -%%%%         
          %%%+     .#%%%*.                     =%%%%-     =%%%%         
          %%%#.      =%#=                      :#%*.      +%%%          
          %%%%-                                          .%%%%          
           %%%*                                          =%%%           
            %%%=                                        :%%%            
             %#-                   ..                   :*%             
            @%+.                   :-                    -%%            
           @%+.                    :=                     =%@           
  %%%@%%%%%#-     .::              +#.             .::     :*%%%%%@%%%  
  %#.:-==:.     .#%%%%%%%=  =     :%%-     =  -%%%%%%%%-      :-==:.+%  
  %#           :#%%%%%%%%%%%%#    +%%#.   +%#%%%%%%%%%%%=           =%  
  %%.        =#%%%%%%%%%%%%%%%%+.-%%%%+.=#%%%%%%%%%%%%%%%%+         *%  
  @%+    +#%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%#*.   -#@  
 %%%%=   .#%%%%%%%%%%+.-=#%%%%%%%%%##%%%%%%%%%#+-:-%%%%%%%%%%%-   .#%%% 
 @%%%%=   .#%%%%%%%%%%#-    :#%%#:    .+%%%-    :*%%%%%%%%%%%-   :#%%%@ 
  @%#-=:    *%%%%%%%%%%%%*++#%%=        -#%%*+*%%%%%%%%%%%%#:   :=-*%@  
   @%#:      -#%%%%%%%%%%%%%%%-          .#%%%%%%%%%%%%%%%+      .+%@   
    @%#-       +%%%%%%%%%%%%=+            -+#%%%%%%%%%%%*.      :*%@    
      %%*:       =#%%%%%%%%-                .#%%%%%%%%+.      .+%%      
       @%%*:.      :#%%%%%%        .:.       #%%%%%%-       .+%%@       
          %%#=:.  .=*###%%%      =#-:+#.     *%%%##*=:  ..=#%%          
            @%%%#+-...   .#.      *%%#:      #:    ..:=#%%%@            
            @%%%%%%#=.    -#                =+.    :*%%%%%%@            
                 @%%%%%%%%%%#   .*%%%%#-   *%%%%%%%%%%%                 
                            %%#%%%%%%%%%%#%%                            
                                  @%%@@                                 
```

```
    ____                                       _   __          __ 
   / __ \____ _______________  ____  ____     / | / /__  _____/ /_
  / /_/ / __ `/ ___/ ___/ __ \/ __ \/ __ \   /  |/ / _ \/ ___/ __/
 / _, _/ /_/ / /__/ /__/ /_/ / /_/ / / / /  / /|  /  __(__  ) /_  
/_/ |_|\__,_/\___/\___/\____/\____/_/ /_/  /_/ |_/\___/____/\__/  
```

**A multi-purpose home cloud — personal infrastructure, local AI, and a place to tinker.**

| | |
|---|---|
| Author | **Tim Borovkov** — [timb.dev](https://timb.dev) · [@timborovkov](https://github.com/timborovkov) |
| Plan version | **0.9.1** (2026-04-18) |
| Repo | [github.com/timborovkov/raccoon-nest](https://github.com/timborovkov/raccoon-nest) |
| License | MIT |

> **In my implementation.** I live in Tallinn, Estonia. My primary domain is `timb.dev` (personal site + service subdomains), with `borovkov.me` as a redirect + catch-all email domain. Inbound mail forwards to `tim@irmin.co`. My ISP is Telia Business Internet, billed to an Estonian OÜ for tax-deductibility. Wherever this plan describes specifics — a domain, an address, an ISP, a tax retention requirement, a euro cost — it reflects that setup. Swap in your own as you adapt it.

---

## Intro — read this first

If you're reading this because something went wrong, or because future-you wants to remember why a decision was made, start here.

**What is RaccoonNest?** A home server setup — two small always-on boxes (a mini PC for infrastructure, a GPU desktop for AI) plus optional peripherals. Runs personal cloud (photos, files), a public website, local LLMs, calendar booking, self-hosted Git, a password manager, a personal AI agent, and a few other things. Fully recoverable from a USB stick + cloud backups. Costs ~€55-90/month to run (mostly internet).

**What are the boxes?**
- **`raccoonnest-main`** — mini PC (Lenovo M720q class), always on, ~10W idle, runs infrastructure
- **`raccoonnest-ai-1`** — SFF workstation + GPU, always on, ~70W idle, runs AI services
- **`raccoonnest-agent`** — optional third box for OpenClaw isolation (P3)

**How is it accessed?** Three independent layers, each with its own purpose:
- **SSH** — direct administrative access to the boxes. Standard OpenSSH on port 22, key auth only, non-root user `tim` with sudo, UFW + fail2ban. Reachable from LAN and via Tailscale; not exposed to the public internet.
- **[Tailscale](https://tailscale.com)** — a mesh VPN that puts your laptop, phone, iPad, and the boxes on the same private network ("tailnet") regardless of physical location. So when you're on hotel Wi-Fi in Singapore, internal dashboards (Immich, Beszel, Dozzle, Syncthing UI) and SSH still work — they reach the boxes over the VPN. Without Tailscale, those internal services would either need to be exposed publicly or only work at home.
- **[Cloudflare Tunnel](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/) + [Access](https://developers.cloudflare.com/cloudflare-one/policies/access/)** — for services that need to be reachable by other people (Cal.com booking, the public site) or by you with email-OTP authentication (Coolify, Vaultwarden admin UI). Public hostnames like `vault.<your-domain>` resolve through Cloudflare; the origin IP is never exposed.

Plain English: **Tailscale = VPN to home network. SSH = direct admin access. Cloudflare = public-facing services and friends-and-family auth.**

**How is this repo organized?** This plan is the spine. Runbooks are in [`plan/60-runbooks/`](./60-runbooks/) — one per operation (full setup, backup, restore, deploy a new service, replace a box, etc.). Architecture Decision Records in [`plan/70-decisions/`](./70-decisions/). Postmortems for incidents in [`plan/80-postmortems/`](./80-postmortems/). Hardware inventory in [`plan/10-hardware/`](./10-hardware/). Pre-install notes in [`plan/20-setup/`](./20-setup/). Service + port registry in [`plan/30-services/`](./30-services/). Guest access patterns in [`plan/35-guest-access/`](./35-guest-access/). Network reference in [`40-network.md`](./40-network.md). Credentials registry in [`50-credentials.md`](./50-credentials.md). Unverified sketches of the scripts, compose templates, config file, and status-page app live in [`../examples/`](../examples/) — see that folder's README before copying anything from it.

**This is a step-by-step build guide.** Not cover-to-cover reading. Skip to the P-tier you're on. Each phase links to the runbooks that execute it.

**If something happens to me:** See [`60-runbooks/succession.md`](./60-runbooks/succession.md). Printed version of the intro + access path lives in the sealed envelope at home.

---

## Table of Contents

**Planning layer**
- [Goals](#goals)
- [Design principles](#design-principles)
- [Architecture](#architecture)
- [Priority tiers](#priority-tiers)
- [Repository layout](#repository-layout)

**Hardware phase**
- [Phase 1 — Shopping](#phase-1-shopping)
  - [P1 shopping (main box)](#p1-shopping-main-box)
  - [P2 shopping (AI box)](#p2-shopping-ai-box)
  - [P3 shopping (nice-to-have)](#p3-shopping-nice-to-have)
  - [USB drive inventory](#usb-drive-inventory)
  - [Where to buy](#where-to-buy)
- [Phase 2 — Assembly](#phase-2-assembly)

**Cross-cutting topics (read before software phase)**
- [Internet service](#internet-service)
- [DNS / Cloudflare / email](#dns--cloudflare--email)
- [Authentication & 2FA](#authentication--2fa)
- [Secrets architecture](#secrets-architecture)
- [Data migration plan](#data-migration-plan)
- [SSH](#ssh)

**Software phase (build in priority order)**
- [Phase 3 — P1: raccoonnest-main operational](#phase-3--p1-raccoonnest-main-operational)
- [Phase 3 — P2: raccoonnest-ai-1 operational](#phase-3--p2-raccoonnest-ai-1-operational)
- [Phase 3 — P2.5: OpenClaw sandboxed](#phase-3--p25-openclaw-sandboxed)
- [Phase 3 — P3: nice-to-haves](#phase-3--p3-nice-to-haves)
- [Phase 3 — P4: optional services](#phase-3--p4-optional-services)

**Operational topics (back-matter)**
- [On-demand vs always-on services](#on-demand-vs-always-on-services)
- [Ongoing maintenance](#ongoing-maintenance)
- [Rate limiting & abuse protection](#rate-limiting--abuse-protection)
- [Cost summary](#cost-summary)
- [Risks & mitigations](#risks--mitigations)
- [Documentation guidelines](#documentation-guidelines)
- [Succession plan](#succession-plan)

---

## Goals

What this setup must provide, with the associated tool choice and one-line rationale. Every tool picked is:
- Free / self-hostable (no SaaS subscriptions)
- Open source
- Actively maintained and popular as of 2026

| Capability | Tool | Rationale |
|---|---|---|
| Personal photo & video backup | [Immich](https://github.com/immich-app/immich) | Best self-hosted photo app; actively developed; mobile auto-upload apps |
| File sync across devices | [Syncthing](https://github.com/syncthing/syncthing) | P2P, no central relay, mature |
| Private VPN between devices | [Tailscale](https://tailscale.com) | WireGuard-based mesh, just-works, free tier enough |
| Public ingress (hide origin IP) | [Cloudflare Tunnel](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/) | Free, no port-forwarding, DDoS protection |
| Inbound email routing | [Cloudflare Email Routing](https://developers.cloudflare.com/email-routing/) | Free catch-all forwarding |
| Outbound email (app → me or user) | [Resend](https://resend.com) | Free 3k/mo, good deliverability |
| Password manager | [Vaultwarden](https://github.com/dani-garcia/vaultwarden) | Bitwarden-compatible, self-hosted, ~30 MB RAM |
| Container orchestration | [Coolify](https://github.com/coollabsio/coolify) | Heroku-like UI, multi-server, Apache 2.0 |
| LLM runtime | [Ollama](https://github.com/ollama/ollama) | Dead-simple local LLM serving |
| LLM chat UI | [Open WebUI](https://github.com/open-webui/open-webui) | Clean, fast, popular |
| LLM power UI (tools, multi-provider) | [LibreChat](https://github.com/danny-avila/LibreChat) | Tool calling, assistants, multi-backend |
| Image generation | [ComfyUI](https://github.com/comfyanonymous/ComfyUI) | Node graph, industry standard |
| Speech to text | [Whisper ASR service](https://github.com/ahmetoner/whisper-asr-webservice) | OpenAI Whisper in a web API wrapper |
| Text to speech | [Kokoro FastAPI](https://github.com/remsky/Kokoro-FastAPI) | Fast, natural voices, GPU-accelerated |
| Agentic coding | [OpenCode](https://opencode.ai) | CLI coding agent using any OpenAI-compatible backend |
| Personal AI agent | OpenClaw | Telegram bot, skills, sandboxed |
| Self-hosted Git | [Forgejo](https://forgejo.org) | MIT fork of Gitea, includes container registry |
| Calendar booking | [Cal.com](https://github.com/calcom/cal.com) | Calendly replacement, open source |
| Document management + OCR | [Paperless-ngx](https://github.com/paperless-ngx/paperless-ngx) | Receipts — a scannable, searchable bucket for anything with a total on it |
| Hardware crypto wallet | [Trezor Safe 3](https://trezor.io/trezor-safe-3) | Open firmware, EAL6+ Secure Element |
| Crypto portfolio tracking (read-only) | [Rotki](https://github.com/rotki/rotki) | Local-first, no keys involved |
| Home dashboard | [Homarr](https://github.com/homarr-labs/homarr) | Drag-and-drop, 40+ integrations, modern |
| System metrics | [Beszel](https://github.com/henrygd/beszel) | Lightweight, GPU stats, modern UI |
| Uptime checks | [Uptime Kuma](https://github.com/louislam/uptime-kuma) | HTTP, port, cert, grouped per client |
| Live container logs | [Dozzle](https://github.com/amir20/dozzle) | Browser-based log streaming |
| Disk health | [Scrutiny](https://github.com/AnalogJ/scrutiny) | S.M.A.R.T. monitoring with dashboard |
| Container CVE scanning | [Trivy](https://github.com/aquasecurity/trivy) | Weekly cron |
| Host hardening audit | [Lynis](https://github.com/CISOfy/lynis) | Monthly cron |
| Push notifications | [ntfy.sh](https://ntfy.sh) | Free, app per topic |
| File encryption (single files) | [age](https://github.com/FiloSottile/age) | Modern, simple, keys or passphrase |
| GUI encrypted vault | [Cryptomator](https://cryptomator.org) | Cross-platform, phone apps included |
| Physical-separation storage | LUKS on dedicated SSD | Plug in when needed, otherwise gone |
| Recovery sticks | Ubuntu bootable USB + age-encrypted bootstrap | Rehydrate any box in ~1h |
| Off-site backup | [Backblaze B2](https://www.backblaze.com/b2) via [restic](https://restic.net) | ~€2-5/month for 300-600 GB |
| Minecraft management | [Crafty Controller](https://craftycontrol.com) | Web UI + API toggle |

---

## Design principles

1. **Two-to-three physical boxes.** Failure isolation, lifecycle separation. [ADR 001](./70-decisions/001-two-boxes.md).
2. **Boring tech.** Ubuntu LTS + Docker + Coolify + mature containers.
3. **Build off-platform when possible.** GitHub Actions → GHCR / Forgejo registry. Coolify pulls, doesn't build. [ADR 005](./70-decisions/005-builds-off-platform.md).
4. **Multi-tier backups with bounded retention.** restic's `forget --prune` keeps storage stable. Never 1,000+ versions of anything.
5. **Document as we build.** Single public GitHub repo. Secrets never committed. Dated entries in CHANGELOG.
6. **No hot crypto keys, ever.** Hardware wallet off-box; RaccoonNest only tracks public addresses. [ADR 004](./70-decisions/004-rotki-for-crypto-portfolio-tracking.md).
7. **Verify every phase before moving on.** Each phase below ends with a verification section — checks you must pass before starting the next.
8. **On-demand where it makes sense.** GPU services and games stopped when idle. [See on-demand section](#on-demand-vs-always-on-services).

---

## Architecture

```
                       Internet
                          │
            ┌─────────────┴─────────────┐
            │                           │
       Cloudflare                  Business ISP
       (DNS + Tunnel              Static public IPv4
       + Access + Email)
            │                           │
            └─────────────┬─────────────┘
                          │
                     Home router
                          │
            ┌──────────┬──┴──┬───────────┐
            │          │     │           │
     raccoonnest-main (ai-1) (agent?)   (future)
       Mini PC    GPU    optional
                  desktop 3rd box
            │      │       │
            └─ Tailscale ──┘
                 │
        ┌────────┴────────┐
    Your laptop       Your phone
    (anywhere)        (anywhere)
```

---

## Priority tiers

Executed in strict order. Don't start a later tier before the earlier one is green.

| Tier | Contents | Purpose | Gate |
|---|---|---|---|
| **P1** | `raccoonnest-main` operational + Cloudflare/DNS/email + core services + backups + docs | Photos flowing, files syncing, VPN working, public site up, backups tested | All P1 verifications pass |
| **P2** | `raccoonnest-ai-1` live, joined to Coolify | LLM inference, image gen, Jupyter, OpenCode on laptop using remote Ollama | All P2 verifications pass |
| **P2.5** | OpenClaw deployed sandboxed | Telegram personal agent, vetted skills | Main + AI stable for ≥1 month |
| **P3** | UPS, smart plugs, hardware wallet, Rotki, Minecraft, vault SSD, Recovery USBs, succession | Resilience + completeness | Applied ad-hoc when convenient |
| **P4** | Optional apps (Memos, Vikunja, n8n, etc.) | Bonus | Deploy when there's genuine need |

---

## Repository layout

Quick map of what's where:

```
RaccoonNest/
├── README.md                          Project intro + stack table
├── CHANGELOG.md                       Placeholder (nothing shipped yet)
├── LICENSE                            MIT
├── .gitignore                         Secrets, exports, real configs
├── plan/                              Pre-implementation — THIS TREE
│   ├── README.md                     Plan TOC + reading order
│   ├── 00-architecture.md            THIS FILE
│   ├── 10-hardware/                  Box specs, peripheral inventory
│   ├── 20-setup/                     Pre-install checklist, BIOS settings
│   ├── 30-services/                  Per-service notes + port registry
│   ├── 35-guest-access/              Patterns for granting others access
│   ├── 40-network.md                 Router, DHCP, Tailscale, Cloudflare
│   ├── 50-credentials.md             WHERE secrets live (no values)
│   ├── 60-runbooks/                  Operational procedures (pre-build)
│   ├── 70-decisions/                 ADRs
│   └── 80-postmortems/               Incident records + template
├── docs/                              Post-implementation — filled as things actually ship
├── examples/                          Unverified sketches of artifacts
│   ├── README.md                     Disclaimer + promotion policy
│   ├── raccoonnest-config.example.json  Shape of the central config
│   ├── scripts/                      bootstrap, backup, power, status…
│   ├── compose-templates/            Docker compose per service
│   └── status-page/                  FastAPI public status page
└── ascii/                            Raccoon + title + motd templates
```

For a detailed inventory of runbooks and what each covers, see [`60-runbooks/README.md`](./60-runbooks/README.md).

### What the config file will look like

The central config is a single JSON file (`raccoonnest-config.json`, gitignored at runtime) that ties together owner info, hardware hostnames, and subdomain mappings. Each bootstrap script reads it plus an `age`-encrypted secrets file. Rough shape:

```jsonc
{
  "owner": {
    "name": "Your Name",
    "primary_email": "you@example.com",
    "forwarding_destination": "your-real-inbox@provider.com"
  },
  "network": {
    "tailnet": "${YOUR_TAILNET_NAME}",
    "static_public_ip": "${ISP_STATIC_IP}"
  },
  "hardware": {
    "raccoonnest-main": { "lan_ip": "192.168.1.50", "role": "infra" },
    "raccoonnest-ai-1": { "lan_ip": "192.168.1.51", "role": "ai", "gpu": "RTX-3060-12GB" }
  },
  "domains": {
    "primary": "your-domain.tld",
    "redirects": ["secondary-domain.tld"]
  },
  "subdomains": {
    "vault": "vault.your-domain.tld",
    "coolify": "coolify.your-domain.tld",
    "receipts": "receipts.your-domain.tld"
  }
}
```

Full sketch in [`../examples/raccoonnest-config.example.json`](../examples/raccoonnest-config.example.json). Not wired to anything yet — it's what the config *will* look like once bootstrap scripts are promoted out of `examples/`.

---

# Phase 1 — Shopping

## P1 shopping (main box)

| # | Item | New/Used | Budget |
|---|---|---|---|
| 1 | Mini PC: Lenovo M720q/M920q/M75q or Dell OptiPlex 3070/5070/7070 Micro or HP EliteDesk 800 G4/G5 Mini. i5 8th gen+, 16-32 GB RAM, NVMe + 2.5" SATA bay | Used | €100-180 |
| 2 | 2.5" SATA SSD 1-2 TB (data) | New | €60-120 |
| 3 | External USB 3 HDD/SSD 2-4 TB (local backup) | New | €70-130 |
| 4 | USB stick 16 GB (Ubuntu installer) | New | €5-8 |
| 5 | Cat 6 Ethernet cable 2-3m | New | €4-8 |
| **P1 total** | | | **€239-446** |

## P2 shopping (AI box)

| # | Item | New/Used | Budget |
|---|---|---|---|
| 6 | SFF/tower: Dell Precision 3640/5820/T3620/T3630, HP Z2 G4/G5/G8, Lenovo ThinkStation P330/P340. i5/i7 9th gen+, 32+ GB RAM, 750W+ PSU, ≥1 PCIe x16 | Used | €150-300 |
| 7 | GPU: RTX 3060 12GB (start) or RTX 3090 24GB (more headroom) | Used | €200-280 / €600-800 |
| 8 | Extra RAM if needed (target 32-64 GB) | Used | €40-100 |
| 9 | NVMe 1-2 TB (model storage) | New | €70-130 |
| 10 | Cat 6 Ethernet cable | New | €4-8 |
| **P2 total (with 3060)** | | | **€464-818** |

## P3 shopping (nice-to-have)

| Category | Item | Budget |
|---|---|---|
| Power | Surge strip APC PE6U2 or Brennenstuhl (≥6 outlets) | €25-40 |
| Power | UPS for main (APC BX950MI ~900VA, ~30 min runtime) | €80-120 |
| Power | UPS for ai-1 (APC BR1500MI or CyberPower CP1500EPFCLCD, ~10-15 min) | €170-220 |
| Remote recovery | Smart plug ×2 ([Shelly Plug S](https://www.shelly.com/products/shelly-plug-s), local API) — from [shelly.com](https://shelly.com) | €40-50 |
| Crypto | [Trezor Safe 3](https://trezor.io/trezor-safe-3) — **trezor.io only**, never a marketplace | ~€75-80 |
| Crypto | Steel seed plate ([Cryptotag](https://cryptotag.io), [Billfodl](https://billfodl.com), or DIY) — direct | €30-80 |
| Encryption | Vault SSD (Samsung T7 250GB USB-C) | €40-60 |
| Secrets cold backup | USB 16GB + [VeraCrypt](https://veracrypt.fr) + [KeePassXC](https://keepassxc.org) `.kdbx` | €10-15 |
| Recovery | USB 64GB × 2 (brand-name, labeled) | €20-30 |
| Off-site backup | External HDD ≥2 TB (rotate quarterly to relative) | €60-100 |
| 2FA (optional) | [YubiKey 5C NFC](https://www.yubico.com/product/yubikey-5c-nfc/) × 2 — from [yubico.com](https://yubico.com) | €110-150 |
| Future | Second GPU (3090) | €600-800 |
| Future | Third box (`raccoonnest-agent`) | €100-180 |

YubiKeys are optional — TOTP via Aegis/Raivo is fine for most accounts. Hardware keys are an upgrade, not a requirement.

## USB drive inventory

| Label | Size | Purpose | Location | P-tier |
|---|---|---|---|---|
| RaccoonNest Installer | 16 GB+ | Ubuntu Server 24.04 ISO | Desk drawer | P1 |
| RaccoonNest Recovery · MAIN | 64 GB | Bootable Ubuntu + bootstrap for `raccoonnest-main` | Desk drawer | P3 |
| RaccoonNest Recovery · AI | 64 GB | Same bootstrap, labeled for AI | Different drawer | P3 |
| RaccoonNest Vault Backup | 16-32 GB VeraCrypt | KeePassXC `.kdbx` + age private key + emergency kit | Backpack | P3 |
| RaccoonNest Vault SSD | 250 GB USB-C | LUKS for sensitive files | Drawer or backpack | P3 |

## Where to buy

- **Used hardware:** your local second-hand electronics marketplaces (eBay, Craigslist, regional equivalents). Refurb sellers with warranty are worth the small premium for a first build.
- **New consumer electronics:** any mainstream online retailer with a real returns policy.
- **Specialty:** [Shelly](https://shelly.com) direct, direct manufacturer stores where possible.
- **Hardware wallet:** **[trezor.io](https://trezor.io) only.** Never Amazon, never eBay. Supply-chain attacks are real.
- **YubiKey:** [yubico.com](https://yubico.com) direct.

> **In my implementation.** Used hardware from [Okidoki.ee](https://okidoki.ee) and [Osta.ee](https://osta.ee) (with [Hinnavaatlus](https://hinnavaatlus.ee) for price comparison). New electronics from [Arvutitark](https://arvutitark.ee), [Klick](https://klick.ee), or [Euronics](https://euronics.ee) — all Estonian retailers.

---

# Phase 2 — Assembly

**Runbook:** See the relevant setup runbook for full steps — [`60-runbooks/full-setup-main.md`](./60-runbooks/full-setup-main.md) or [`60-runbooks/full-setup-ai.md`](./60-runbooks/full-setup-ai.md). Also read [`20-setup/pre-install-checklist.md`](./20-setup/pre-install-checklist.md) and [`20-setup/bios-settings.md`](./20-setup/bios-settings.md) before install day.

### `raccoonnest-main` assembly

1. Open mini PC (one or two screws)
2. Install 2.5" SATA SSD in internal bay
3. Verify RAM seated
4. Close, place on shelf with airflow

### `raccoonnest-ai-1` assembly (P2)

1. Open desktop
2. Install GPU in top PCIe x16 slot, connect PCIe power cables
3. Install extra RAM if needed
4. Install data NVMe
5. Verify PSU headroom (3060 ≈ 170W, 3090 ≈ 350W; PSU should be 1.5× peak)
6. Close, place with airflow

### Power chain

P1 minimal: boxes plug directly into wall (accepted risk; AC Power Recovery mitigates most outages).

P3 full:
```
Wall → Surge strip
       ├── Smart plug A → UPS A → raccoonnest-main
       └── Smart plug B → UPS B → raccoonnest-ai-1
```

### Network

- Both boxes ethernet to router
- Router: DHCP reservations `192.168.1.50` (main), `192.168.1.51` (ai-1), `192.168.1.60`/`61` (smart plugs)
- Full network reference: [`40-network.md`](./40-network.md)

### BIOS

Common settings applied to both boxes — see [`20-setup/bios-settings.md`](./20-setup/bios-settings.md). Key points: AC Power Recovery Always On, virtualization enabled, BIOS password set.

### Verification (Phase 2)

- [ ] Both boxes power on and POST
- [ ] Both boxes see ethernet link (router shows them)
- [ ] AC Power Recovery tested: pull power, replug, box auto-boots
- [ ] BIOS passwords set and recorded in Vaultwarden (or on paper until Vaultwarden exists)
- [ ] Serial numbers recorded in [`10-hardware/`](./10-hardware/) files

---

# Internet service

**What you need:** a business-grade connection from your ISP with a static public IPv4, high bandwidth (≥500 Mbps down, ≥100 up), no data caps, and bring-your-own-router allowed. SLA upgrades are unnecessary at this scale. If your residential plan can give you a static IP as an add-on, that works too — the constraint is "IP doesn't change" more than "contract is Business."

See [ADR 003](./70-decisions/003-business-internet-and-static-ip.md) for the full decision context.

> **In my implementation.** [Telia Business Internet](https://telia.ee/en/ari/internet-ja-tookoht/internet-arikliendile/) at 1 Gbps fibre, static IP included free, billed to my Estonian OÜ for tax-deductibility (~€40-60/month +VAT). Ordered via Telia's address checker for my home address in Tallinn. Bring-your-own-router. Telia is the only Estonian provider that gives a static IP with a normal consumer-grade fibre plan under a business contract.

### Verification (Internet)

- [ ] Contract active, billing confirmed
- [ ] Static IP confirmed via `curl https://ifconfig.me` — value recorded in `raccoonnest-config.json`
- [ ] Static IP whitelisted at ≥1 client system (proves it actually works)

---

# DNS / Cloudflare / email

Full details in runbook: [`60-runbooks/cloudflare-setup.md`](./60-runbooks/cloudflare-setup.md).

Summary:

## Domains

You'll want at least one primary domain (personal site + all service subdomains). A secondary redirect-and-email-only domain is optional but handy as a "vanity/alias" identity.

**Move DNS to Cloudflare** for any domain you point at RaccoonNest (keep the registrar wherever you already have it — see [domain renewals](#domain-renewals) below). Cloudflare DNS is free, fast, and unlocks everything else in this section.

> **In my implementation.** Primary: `timb.dev` (personal site, all service subdomains, outbound email). Secondary: `borovkov.me` (redirect-only + catch-all email forwarding, points at `timb.dev`). Both registered at [Namecheap](https://www.namecheap.com), DNS on Cloudflare.

## Cloudflare Email Routing (inbound)

Free. Catch-all rule per domain: `*@<your-domain>` → `<your-real-inbox>`. Destination changeable in 2 clicks. See [Cloudflare Email Routing docs](https://developers.cloudflare.com/email-routing/).

> **In my implementation.** Both `*@timb.dev` and `*@borovkov.me` forward to `tim@irmin.co` (my real working inbox hosted elsewhere).

## Resend (outbound)

For services that send mail (Cal.com booking confirmations, Coolify alerts, Vaultwarden notifications, Uptime Kuma alerts):
- Sign up at [resend.com](https://resend.com)
- Add your primary domain as a sending domain
- Cloudflare gets Resend's SPF include, DKIM CNAME, bounce MX records
- API key used as SMTP password in every app that sends mail

Resend free tier: 3,000 emails/month. Way more than this setup needs.

Resend also supports inbound parsing (a paid feature). Since Cloudflare Email Routing does catch-all forwarding free, we stick with Cloudflare for inbound.

## DMARC / SPF / DKIM

These three records make email from your domain actually deliverable and prevent spoofing.

- **SPF** (TXT on `<your-domain>`): `v=spf1 include:_spf.mx.cloudflare.net include:amazonses.com ~all`
  - `_spf.mx.cloudflare.net` covers Cloudflare Email Routing
  - `amazonses.com` (or whatever Resend provides) covers Resend sending
- **DKIM** (CNAME records): Cloudflare adds its own; Resend gives you theirs. Both live as CNAMEs.
- **DMARC** (TXT on `_dmarc.<your-domain>`): `v=DMARC1; p=quarantine; rua=mailto:<your-inbox>; pct=100; adkim=s; aspf=s`
  - Start with `p=quarantine`; upgrade to `p=reject` after a month of clean aggregate reports

Same records on any secondary/redirect domain scaled down (no outbound via Resend unless you set it up; just Cloudflare Email Routing records).

## Redirects

Free via Cloudflare Redirect Rules (www → apex, and secondary-domain → primary):
- `www.<primary>` → `https://<primary>${uri}` (301)
- `<secondary>` → `https://<primary>${uri}` (301)
- `www.<secondary>` → `https://<primary>${uri}` (301)

## Cloudflare Tunnel

[Tunnel](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/) runs `cloudflared` on `raccoonnest-main`, presents public subdomains without opening any port. Public hostnames added via Zero Trust UI.

## Cloudflare Access

[Access](https://developers.cloudflare.com/cloudflare-one/policies/access/) policies gate admin UIs behind email OTP. Per-subdomain configuration in the cloudflare-setup runbook.

## Domain renewals

Low priority. Namecheap auto-renew on. Calendar reminder 60 days ahead. Option to transfer registration to Cloudflare Registrar (cheaper renewals, same DNS) when renewal approaches — documented alongside the normal renewal.

### Verification (DNS/email)

- [ ] `dig <primary-domain> NS` returns Cloudflare nameservers
- [ ] `dig <secondary-domain> NS` returns Cloudflare nameservers (if you have one)
- [ ] Email to `anything@<primary-domain>` arrives at your real inbox
- [ ] Email to `anything@<secondary-domain>` arrives at your real inbox
- [ ] `curl -I https://www.<primary-domain>` returns 301 to apex
- [ ] `curl -I https://<secondary-domain>` returns 301 to primary
- [ ] Resend sending domain verified (all DNS records green in Resend UI)
- [ ] Test email sent via Resend dashboard arrives
- [ ] DMARC record in place with `p=quarantine`
- [ ] Tunnel connected (`cloudflared` running, Cloudflare UI shows "connected")
- [ ] Calendar reminder for domain renewals set

---

# Authentication & 2FA

Simple. No overthinking.

- **Servers** (`raccoonnest-main`, `raccoonnest-ai-1`): SSH key auth only, no passwords. UFW + fail2ban. No 2FA — keys + firewall is the strategy.
- **Per-service**: each service either provides 2FA or doesn't. Enable it where offered (GitHub, Cloudflare, Bitwarden, Tailscale, Backblaze, OpenAI, Resend, Namecheap).
- **TOTP app**: [Aegis](https://getaegis.app) (Android) or [Raivo](https://raivo-otp.com) (iOS). Both open source, encrypted backup to file.
- **Backup codes**: print all critical accounts' backup codes, store in the sealed paper envelope at home.
- **Hardware keys** (optional P3 upgrade): YubiKey 5C NFC × 2. Register as security keys on accounts that support WebAuthn — gives stronger resistance to phishing.

Inventory of which accounts have 2FA and how, in [`50-credentials.md`](./50-credentials.md).

---

# Secrets architecture

Three layers. Lose any one, still safe.

| Layer | Form | Purpose | Refresh |
|---|---|---|---|
| **Vaultwarden** at `vault.<your-domain>` | Live vault, clients sync | Primary working copy | continuous |
| **Encrypted USB in backpack** | [VeraCrypt](https://veracrypt.fr) volume with [KeePassXC](https://keepassxc.org) `.kdbx` | Cold backup (includes age private key + Vaultwarden emergency export) | quarterly |
| **Sealed paper envelope at home** | Printed master passwords, recovery codes, age key | Recovery of last resort | quarterly, co-scheduled with USB refresh |

The master Vaultwarden password is **never** stored digitally — memorized + on paper.

Everything else (service passwords, API keys, LUKS passphrases) lives in Vaultwarden. The `restic` repo is encrypted with a passphrase also in Vaultwarden + on paper — so B2 backups are safe even if every RaccoonNest disk is lost.

**Crucial design note:** the `restic` repo passphrase is **separately storable** from everything else, so if you lose Vaultwarden, you can still decrypt B2 with the paper-envelope copy. This is what makes catastrophic-loss recovery possible.

Full inventory with rotation cadence in [`50-credentials.md`](./50-credentials.md). Rotation procedures in [`60-runbooks/secret-rotation.md`](./60-runbooks/secret-rotation.md).

---

# Data migration plan

Moving existing data into RaccoonNest. Documented per source; full details in [`60-runbooks/data-migration.md`](./60-runbooks/data-migration.md).

| Source | Target | Priority | How |
|---|---|---|---|
| Google Photos | Immich | **High** (preserve timestamps + metadata) | [Google Takeout](https://takeout.google.com) → [immich-go](https://github.com/simulot/immich-go) — preserves EXIF + album structure |
| iCloud Photos / iPhone camera roll | Immich | High | Immich mobile app auto-upload (ongoing); old archive via Takeout-like export |
| Chrome/Keychain passwords | Vaultwarden | **Low — optional** | Guide in [`60-runbooks/bitwarden-migration.md`](./60-runbooks/bitwarden-migration.md) but may skip; use Vaultwarden for new credentials only |
| Documents, contracts, receipts | Paperless-ngx | Medium | Manually drop into consume folder as you encounter them |
| GitHub repos | Mirror to Forgejo | Medium | `git clone --mirror` → `git push --mirror` one-time, then periodic |
| Revolut / financial | Syncthing (CSV archive) | Low | Monthly manual CSV export |

---

# SSH

The real one. Standard OpenSSH, not Tailscale's convenience layer.

## Per-box configuration

Applied during `full-setup-main.md` and `full-setup-ai.md`. Verified after every box rebuild.

- **Port:** 22 (default — no security through obscurity)
- **Daemon:** OpenSSH server, package `openssh-server`
- **Listening interfaces:** loopback + LAN + tailnet only. Public WAN access not exposed (no port forward).
- **User:** `tim` (regular user with sudo). Created during install. Never `root`.
- **Authentication:** key-only. Password auth disabled (`PasswordAuthentication no`).
- **Root login:** disabled (`PermitRootLogin no`).
- **Other tightening:**
  - `PermitEmptyPasswords no`
  - `KbdInteractiveAuthentication no`
  - `X11Forwarding no`
  - `AllowUsers tim` (whitelist)
  - `LoginGraceTime 30`
  - `MaxAuthTries 3`
- **Firewall:** UFW default deny, allow port 22 from LAN (`192.168.1.0/24`) and from tailnet interface. UFW does NOT allow port 22 from anywhere else.
- **Brute-force protection:** fail2ban with the default `sshd` jail (5 failures = 1h ban).

This is enough hardening on its own. Tailscale is **not** a substitute — Tailscale extends *reachability* of port 22 to anywhere via VPN; it doesn't replace the auth layer underneath.

## SSH key management

Central inventory so it doesn't become a mess. Master copy in [`50-credentials.md`](./50-credentials.md); summary here:

| Device | Key file | Reaches |
|---|---|---|
| Laptop (primary) | `~/.ssh/id_ed25519` | main, ai-1, Forgejo, GitHub, all client VPSs |
| iPad / secondary | `~/.ssh/id_ed25519` (per-device) | main, ai-1, Forgejo, GitHub |
| Phone | `~/.ssh/id_ed25519` inside [Termius](https://termius.com) (or [Blink](https://blink.sh) on iOS) | main, ai-1 (when on tailnet) |
| `tim@raccoonnest-main` | `~/.ssh/id_ed25519` | ai-1 (for nightly rsync backups) |
| Coolify-managed | Coolify's own key | ai-1 (Coolify's deploy access) |

Rules:
- Generate one key per device, never share keys across devices
- Each key is passphrase-protected; passphrases in Vaultwarden as `ssh-key-<device>-passphrase`
- Public keys committed to [`50-credentials.md`](./50-credentials.md) for audit
- Rotate every 2 years OR immediately on device loss
- When retiring a device, remove its key from every `authorized_keys` BEFORE wiping/selling

Full procedures: [`60-runbooks/ssh-key-management.md`](./60-runbooks/ssh-key-management.md).

## Reaching SSH from outside the LAN

Two options:

1. **Tailscale** (recommended) — `ssh tim@raccoonnest-main` works from anywhere if your device is on the tailnet. Real SSH, real keys, just reachable through Tailscale's VPN. This is the primary remote-access path.
2. **Forgejo SSH on port 2222** — only for git operations on Forgejo, exposed publicly via router port-forward. Not a general SSH path.

There's no general public SSH on port 22. If Tailscale is unreachable for some reason (rare), you have to be physically at home or at a known LAN.

---

# Phase 3 — P1: raccoonnest-main operational

**Goal:** `raccoonnest-main` fully operational, backed up, monitored, documented. Public website live.

Runbooks executed in order:

### Step 1 — Base install
Runbook: [`60-runbooks/full-setup-main.md`](./60-runbooks/full-setup-main.md)

Ubuntu 24.04 LTS, LUKS on data + backup drives, SSH key auth, UFW, fail2ban, Tailscale, Docker. Ends with Coolify installed at port 8000.

### Step 2 — Cloudflare (DNS + email + tunnel + access)
Runbook: [`60-runbooks/cloudflare-setup.md`](./60-runbooks/cloudflare-setup.md)

Everything from the DNS section above executed in detail.

### Step 3 — Coolify configuration
Runbook: [`60-runbooks/coolify-setup.md`](./60-runbooks/coolify-setup.md)

Admin account, B2 integration for Coolify's own backups, Resend + ntfy notifications, build caps, project layout.

### Step 4 — Vaultwarden
Runbook: [`60-runbooks/vaultwarden-setup.md`](./60-runbooks/vaultwarden-setup.md)

Deploy, expose at `vault.<your-domain>` via CF Access, create admin account, install Bitwarden clients on laptop + phone, enable 2FA, configure [quarterly cold backup](./60-runbooks/bitwarden-cold-backup.md).

Compose template sketch: [`examples/compose-templates/vaultwarden.yml`](../examples/compose-templates/vaultwarden.yml)

### Step 5 — Backups
Runbook: [`60-runbooks/backups-setup.md`](./60-runbooks/backups-setup.md)

restic to local + B2. **Bounded retention per dataset** — storage cannot grow unboundedly, even with daily snapshots forever. Nightly cron. First manual restore test before moving on.

**Retention table (canonical):**

| Tag | Dataset | What it backs up | Local retention | B2 retention | Why these numbers |
|---|---|---|---|---|---|
| `immich` | Photos / videos | `/mnt/data/immich/library` (excl. cache, thumbs, transcodes) | 7d / 4w / 6m | 7d / 4w / 6m | Photos rarely change once added → restic dedup keeps storage near 1× library size; ~17 snapshots is plenty for "I deleted by accident a month ago" |
| `files` | Syncthing folders | `/mnt/data/sync` | 7d / 4w / 3m | 7d / 4w / 3m | Active editing; 14 snapshots covers a quarter |
| `dbs` | Postgres dumps | `/mnt/data/dbdumps` (gzipped nightly) | 14d / 4w / 3m | 14d / 4w / 3m | DBs change daily; 21 snapshots for point-in-time |
| `coolify` | Coolify's own state | `/mnt/data/coolify` | 7d / 4w / 2m | 7d / 4w / 2m | Coolify already manages its internal backup; we just need disaster recovery |
| `ai` | AI box mirror | `/mnt/data/ai-mirror` (configs only — models re-pullable) | 7d / 2w / 2m | 7d / 2w / 2m | 11 snapshots, models excluded from backup entirely |
| `vault` | Vaultwarden DB + attachments | `/mnt/data/vaultwarden` | 14d / 4w / 6m | 14d / 4w / 6m | Critical → longer recovery window for "I deleted that entry months ago"; 24 snapshots |
| `financial` | Paperless docs + Rotki + future invoicing | `/mnt/data/paperless`, `/mnt/data/rotki` | 14d / 4w / 12m | 14d / 4w / 12m | Multi-year tax/accounting retention is satisfied by restic having the latest snapshot continuously, not by 84 historical versions. 30 snapshots → enough rollback granularity. See "In my implementation" note below. |
| `minecraft` | World saves | `/mnt/data/minecraft` (only when toggled on) | 7d / 2w | 7d / 2w | Just a game; rollback-griefer use case |
| `app-data` | Forgejo, Cal.com, OpenClaw, Next.js, Homarr, LibreChat | their data dirs | 7d / 4w / 3m | 7d / 4w / 3m | 14 snapshots for routine recovery |

**Plain English:** dataset-by-dataset, restic keeps only what's listed. Old snapshots beyond the policy are removed nightly by `restic forget --prune` after the new snapshot. Storage settles at a steady level rather than growing forever.

**Restic dedup:** chunks shared across snapshots are stored once. So 24 vault snapshots ≈ ~150 MB on disk despite the vault being ~50 MB live. 17 immich snapshots ≈ ~1.05× the live library size, not 17×.

**Storage projection at steady state** (rough):
- Local restic repo: 200-400 GB on the external backup drive
- B2: 200-500 GB depending on photo library growth
- Both reach a plateau within ~6 months of operation, then grow only at the rate of new content

**The two backup layers are independent:**
- restic local + restic B2 — your nightly script
- Coolify's own S3 backup to B2 — Coolify writes to a different B2 bucket; covers Coolify's metadata

If both fail simultaneously, Recovery USB + the printed envelope still get you back up.

Script sketch: [`examples/scripts/backup.sh`](../examples/scripts/backup.sh)

> **In my implementation.** Estonian OÜ bookkeeping rules require 7 years of financial record retention. The `financial` tag's 30 deduplicated snapshots satisfy that — the latest snapshot always contains the full set of records, and 12 months of monthly snapshots gives me more than enough rollback granularity. I don't need 84 historical versions of every receipt; I need the *current* set to still be there in year 7.

**Verifying retention is actually enforced** — after the first month or two, run:
```bash
sudo /root/scripts/backup-status.sh
```
Shows current snapshot count per tag against policy max, plus repo sizes and free space. Run during quarterly maintenance, or anytime you suspect storage is misbehaving. Full troubleshooting in [`60-runbooks/backup-retention.md`](./60-runbooks/backup-retention.md).

### Step 6 — Core services
Runbooks per service:
- Immich (via Coolify one-click template)
- Syncthing (via Coolify one-click template)
- Paperless-ngx — [`60-runbooks/paperless-setup.md`](./60-runbooks/paperless-setup.md), compose sketch: [`paperless.yml`](../examples/compose-templates/paperless.yml)
- Cal.com — [`60-runbooks/calcom-setup.md`](./60-runbooks/calcom-setup.md), compose sketch: [`calcom.yml`](../examples/compose-templates/calcom.yml)
- Forgejo — [`60-runbooks/forgejo-setup.md`](./60-runbooks/forgejo-setup.md), compose sketch: [`forgejo.yml`](../examples/compose-templates/forgejo.yml)
- Next.js personal site — [`60-runbooks/deploy-personal-site.md`](./60-runbooks/deploy-personal-site.md)
- Homarr dashboard — compose sketch: [`homarr.yml`](../examples/compose-templates/homarr.yml)

### Step 7 — Monitoring
Runbook: [`60-runbooks/monitoring-setup.md`](./60-runbooks/monitoring-setup.md)

[Beszel](https://github.com/henrygd/beszel) (metrics), [Uptime Kuma](https://github.com/louislam/uptime-kuma) (checks), [Dozzle](https://github.com/amir20/dozzle) (logs), [Scrutiny](https://github.com/AnalogJ/scrutiny) (disk health), vnstat (bandwidth), [Trivy](https://github.com/aquasecurity/trivy) (weekly CVE scan), [Lynis](https://github.com/CISOfy/lynis) (monthly host audit), [ntfy.sh](https://ntfy.sh) (push).

Compose sketch: [`monitoring-stack.yml`](../examples/compose-templates/monitoring-stack.yml)

### Step 8 — Status page
FastAPI app sketch in [`examples/status-page/`](../examples/status-page/), deployed as a Coolify app on `raccoonnest-main:3050`, exposed at `raccoonnest-main.<your-domain>`.

### Step 9 — Documentation discipline
Runbook: [`60-runbooks/doc-discipline.md`](./60-runbooks/doc-discipline.md)

Establishes the rules for keeping docs current: same-day updates, CHANGELOG per commit, Syncthing replication of `~/runbook` to laptop for offline access.

## Verification (P1 — "Done When")

- [ ] SSH `raccoonnest-main` from phone on cellular works (via Tailscale)
- [ ] Photos auto-upload from phone to Immich
- [ ] Syncthing mirrors laptop + phone + main
- [ ] `<primary-domain>` serves Next.js site
- [ ] Emails to `*@<primary-domain>` and `*@<secondary-domain>` arrive at your real inbox
- [ ] `<secondary-domain>` + `www.*` redirect to `<primary-domain>`
- [ ] `receipts.<primary-domain>` (Paperless) OCRs uploaded receipts
- [ ] `calendar-booking.<primary-domain>` (Cal.com) accepts bookings, sends Resend confirmations
- [ ] `git.<primary-domain>` hosts ≥1 repo and ≥1 container image
- [ ] `coolify.<primary-domain>` accessible behind CF Access
- [ ] `vault.<primary-domain>` runs Vaultwarden; clients pointing at it
- [ ] `home.raccoonnest-main.<tailnet>` shows Homarr dashboard
- [ ] `restic snapshots` shows nightly backups with per-tag retention working
- [ ] Coolify's S3 backup to B2 runs nightly
- [ ] **Restore test successful** (deleted file restored from B2)
- [ ] Static IP confirmed; whitelisted at ≥1 client system
- [ ] GitHub repo has current docs; printed copy of plan at home
- [ ] 2FA on Bitwarden, Cloudflare, GitHub, Tailscale; backup codes printed
- [ ] Google Photos migration drafted; at least a test batch imported to Immich successfully

---

# Phase 3 — P2: raccoonnest-ai-1 operational

**Goal:** AI box live, added to Coolify, AI services accessible, OpenCode on laptop using remote Ollama.

### Step 1 — Base install + NVIDIA stack
Runbook: [`60-runbooks/full-setup-ai.md`](./60-runbooks/full-setup-ai.md)

Same base as main + NVIDIA drivers + NVIDIA Container Toolkit + [Ollama](https://github.com/ollama/ollama) installed bare-metal (not containerized — cleaner GPU access).

### Step 2 — Add to Coolify as second server
Runbook: [`60-runbooks/add-coolify-server.md`](./60-runbooks/add-coolify-server.md)

### Step 3 — AI services
Runbook: [`60-runbooks/ai-services-setup.md`](./60-runbooks/ai-services-setup.md)

| Service | Subdomain | Access |
|---|---|---|
| Ollama API | `ollama-api.<primary-domain>` | CF Access service token |
| [Open WebUI](https://github.com/open-webui/open-webui) | `ollama-chat.<primary-domain>` | CF Access |
| [LibreChat](https://github.com/danny-avila/LibreChat) | `librechat.<primary-domain>` | CF Access |
| [ComfyUI](https://github.com/comfyanonymous/ComfyUI) | `comfyui.<primary-domain>` | CF Access (on-demand) |
| [Whisper ASR](https://github.com/ahmetoner/whisper-asr-webservice) | tailnet only | Tailscale |
| [Kokoro TTS](https://github.com/remsky/Kokoro-FastAPI) | tailnet only | Tailscale |
| [Jupyter](https://quay.io/repository/jupyter/pytorch-notebook) | `jupyter.<primary-domain>` | CF Access + Jupyter token (on-demand) |

**Two chat UIs side by side:**
- **Open WebUI** — daily driver. Simple, fast, great default experience.
- **LibreChat** — power UI. Tools/function calling, multi-provider routing, assistants, plugins. Use when doing more structured work.

Both point at the same Ollama instance. Both run parallel; they don't conflict.

Compose sketches:
- [`open-webui.yml`](../examples/compose-templates/open-webui.yml)
- [`librechat.yml`](../examples/compose-templates/librechat.yml)
- [`comfyui.yml`](../examples/compose-templates/comfyui.yml)
- [`whisper-kokoro.yml`](../examples/compose-templates/whisper-kokoro.yml)
- [`jupyter.yml`](../examples/compose-templates/jupyter.yml)

### Step 4 — OpenCode on laptop
Runbook: [`60-runbooks/opencode-setup.md`](./60-runbooks/opencode-setup.md)

Laptop's [OpenCode](https://opencode.ai) configured with CF Access service token and `ollama-api.<primary-domain>` as backend.

### Step 5 — Status page + monitoring agents
Same FastAPI status page, deployed on ai-1 at `raccoonnest-ai-1.<primary-domain>`. Beszel agent installed, reports GPU metrics.

## Verification (P2)

- [ ] SSH `raccoonnest-ai-1` from phone on cellular works
- [ ] `nvidia-smi` shows GPU
- [ ] `docker run --rm --gpus all nvidia/cuda:12.4.0-base-ubuntu22.04 nvidia-smi` works
- [ ] `curl http://raccoonnest-ai-1:11434/api/tags` lists Ollama models
- [ ] `ollama-chat.<primary-domain>` talks to Ollama from Open WebUI
- [ ] `librechat.<primary-domain>` talks to Ollama from LibreChat
- [ ] OpenCode on laptop uses `ollama-api.<primary-domain>` end-to-end
- [ ] AI-1 added as Coolify server
- [ ] `jupyter.<primary-domain>`, `comfyui.<primary-domain>` work (may be stopped by default per on-demand pattern)
- [ ] `ai-mirror` rsync from main → ai-1 running nightly

---

# Phase 3 — P2.5: OpenClaw sandboxed

**Goal:** Sandboxed personal agent on Telegram, connected to useful APIs, doing useful things.

Runbook: [`60-runbooks/openclaw-setup.md`](./60-runbooks/openclaw-setup.md). Compose sketch: [`openclaw.yml`](../examples/compose-templates/openclaw.yml).

Key decisions:
- Deployed on `raccoonnest-main` with heavy Docker hardening (`read_only`, `cap_drop: ALL`, `no-new-privileges`, dedicated network, resource caps)
- Telegram bot only (your user ID on allowlist, everyone else rejected)
- OpenAI API primary, Ollama fallback for privacy-sensitive tasks
- Every skill vetted with [Cisco Skill Scanner](https://github.com/cisco-foundation-ai/skill-scanner) before installation
- Auto-update via Watchtower

Escalation path: dedicated third box (`raccoonnest-agent`) if Docker sandbox proves insufficient. P3 decision.

## Verification (P2.5)

- [ ] `agent.<primary-domain>` responds behind CF Access
- [ ] Telegram bot responds to your user ID only, ignores others
- [ ] Container running with all hardening flags verified (`docker inspect`)
- [ ] ≥3 vetted skills installed, documented in `30-services/openclaw-skills.md`
- [ ] Trivy weekly scan catches OpenClaw container CVEs

---

# Phase 3 — P3: nice-to-haves

Deploy ad-hoc. All documented, all optional.

### UPS + smart plugs + surge protection
Runbook: [`60-runbooks/ups-smartplug-setup.md`](./60-runbooks/ups-smartplug-setup.md)

Verification:
- [ ] Both UPSes report ONLINE via `apcaccess`
- [ ] Pulling wall power triggers `onbattery` → ntfy alert
- [ ] Smart plug cycle script works from another device

### Hardware crypto wallet + Rotki
Runbooks: [`60-runbooks/crypto-wallet-safety.md`](./60-runbooks/crypto-wallet-safety.md), Rotki deployment via Coolify.

Verification:
- [ ] Trezor initialized from `trezor.io`, PIN set, seed paper+ offsite
- [ ] Paper seed copy verified matches before funding
- [ ] Rotki tracks BTC / ETH / SOL via public info only
- [ ] Test send + receive succeeds

### File encryption stack
Runbooks: [`file-encryption.md`](./60-runbooks/file-encryption.md), [`cryptomator-setup.md`](./60-runbooks/cryptomator-setup.md), [`mount-vault.md`](./60-runbooks/mount-vault.md), [`secure-deletion.md`](./60-runbooks/secure-deletion.md)

Verification:
- [ ] age keypair generated; public + private stored across three layers
- [ ] LUKS vault SSD mounts/unmounts cleanly
- [ ] Cryptomator vault mounts on laptop + phone

### Minecraft (toggleable)
Runbook: [`60-runbooks/minecraft-toggle.md`](./60-runbooks/minecraft-toggle.md). Compose sketch: [`crafty.yml`](../examples/compose-templates/crafty.yml).

Verification:
- [ ] `mc-admin.<primary-domain>` loads Crafty Controller
- [ ] Can start MC server via Crafty UI
- [ ] `mc.<primary-domain>` reachable from outside LAN
- [ ] Server stops cleanly, RAM freed

### Guest access
Runbook: [`35-guest-access/README.md`](./35-guest-access/README.md)

Verification:
- [ ] All guest access patterns documented
- [ ] Registry up to date in `50-credentials.md`

### Client monitoring + status pages
Runbook: [`60-runbooks/client-monitoring-setup.md`](./60-runbooks/client-monitoring-setup.md)

Verification:
- [ ] ≥1 client's monitoring configured with per-client status page

### Recovery USBs
Runbooks: [`recovery-usb-build.md`](./60-runbooks/recovery-usb-build.md), [`recovery-usb-use.md`](./60-runbooks/recovery-usb-use.md), [`recovery-usb-rebuild.md`](./60-runbooks/recovery-usb-rebuild.md)

Verification:
- [ ] Both sticks built, labeled, stored in separate locations
- [ ] Test-boot verified
- [ ] Calendar reminder for quarterly rebuild set

### Succession + emergency kit
Runbook: [`60-runbooks/succession.md`](./60-runbooks/succession.md)

Verification:
- [ ] Successor briefed
- [ ] Sealed envelope at home contains current passwords + instructions
- [ ] Vaultwarden emergency access configured for trusted contact

---

# Phase 3 — P4: optional services

Lower-priority apps. Deploy any subset — they're independent. Each decision links to the project for further evaluation.

**Dashboard & home page:**
- [Homarr](https://github.com/homarr-labs/homarr) — already in P1; the home dashboard

**Notes & productivity:**
- [Memos](https://github.com/usememos/memos) — lightweight quick-capture notes (Twitter-for-yourself). Apache 2.0, 30k+ stars.
- [Vikunja](https://github.com/go-vikunja/vikunja) — task management with kanban, lists, calendars. AGPL, 10k+ stars, active. **Winner over Planka** — more features, more active, supports both list and board views.

**Development:**
- [code-server](https://github.com/coder/code-server) — VS Code in browser. MIT, 70k+ stars, actively maintained. **Winner over Gitpod self-hosted** — Gitpod Self-Managed is more complex and moving away from self-hosting. Deploy on `raccoonnest-ai-1` to get GPU access for AI-assisted coding.
- [n8n](https://github.com/n8n-io/n8n) — workflow automation. Sustainable use license (free for personal use). Only worth deploying once you have specific workflows in mind. Ideas: scheduled GitHub issue creation, Revolut CSV auto-archive to Paperless, periodic health-check composition.
- [Excalidraw](https://github.com/excalidraw/excalidraw) — sketchy hand-drawn style diagramming. Quick whiteboard-vibe sketches, brainstorming, rough architecture. You already use it. Self-hostable container available.
- [Drawio (drawio-desktop)](https://github.com/jgraph/drawio-desktop) / [drawio web](https://github.com/jgraph/drawio) — structured diagramming with shape libraries (UML, AWS/Azure/GCP icons, BPMN, network diagrams). Different purpose from Excalidraw: Drawio for "I need a precise architecture diagram with the right cloud icons," Excalidraw for "let me think this through visually." Both worth having.

**Utility:**
- [IT-Tools](https://github.com/CorentinTh/it-tools) — big Swiss Army knife of dev utilities in one page (JWT decoder, UUID gen, formatters, etc.). GPL-3.0.
- [CyberChef](https://github.com/gchq/CyberChef) — data transformations (encoding, hashing, crypto). Apache 2.0, 30k+ stars.
- [Scrutiny](https://github.com/AnalogJ/scrutiny) — already in P1 monitoring; S.M.A.R.T. disk dashboard.

**AI-adjacent:**
- [Perplexica](https://github.com/ItzCrazyKns/Perplexica) — self-hosted Perplexity-like search. MIT. Uses your Ollama.
- [Flowise](https://github.com/FlowiseAI/Flowise) — visual LLM workflow builder. Apache 2.0. Deploy if/when you have specific LLM orchestration needs (agents, chained prompts, document Q&A over your notes). Without a concrete use case, it's solution-in-search-of-problem.

**Knowledge:**
- [BookStack](https://github.com/BookStackApp/BookStack) — wiki. MIT, 16k+ stars. Deploy if/when you want a wiki beyond markdown-in-GitHub. You already document as `.md` in repos, so this is low priority.

**Personal finance (future):**
- Custom Next.js accounting / invoicing tool planned for later. Reserved subdomain `invoicing.<primary-domain>`. See [ADR 008](./70-decisions/008-deferring-personal-finance-tooling.md).

**Media (if ever needed):**
- [Jellyfin](https://github.com/jellyfin/jellyfin) — movies, shows you own
- [Navidrome](https://github.com/navidrome/navidrome) — music server with Subsonic-compatible apps
- [Audiobookshelf](https://github.com/advplyr/audiobookshelf) — audiobooks + podcasts

**Not deploying (explicitly):**
- **AdGuard Home / Pi-hole** — DNS-based blocking silently breaks sites. Too likely to cause invisible "why can't I access this work thing" problems while traveling. Excluded.
- **Planka** — Vikunja is more capable.
- **Firefly III** — superseded by the planned custom tool.

### Verification (P4)

Per-service, when deployed:
- [ ] Added to `plan/30-services/<service>.md`
- [ ] Port registered in `plan/30-services/ports.md`
- [ ] Backup path covered in `backup.sh`
- [ ] Uptime Kuma monitor added
- [ ] If GPU-using, added to on-demand profile (see below)

---

# On-demand vs always-on services

Most services should be always-on because they hold data that must be reachable (Immich, Vaultwarden, Paperless, Forgejo, etc.). Some are fine stopped when not in use — saves 2-4 GB RAM on the AI box, occasional CPU cycles, and in some cases electricity.

**Profile classification:**

| Profile | Services | Why always-on / on-demand |
|---|---|---|
| `always-on` (default) | Immich, Syncthing, Vaultwarden, Paperless, Forgejo, Cal.com, Next.js site, Coolify, Homarr, monitoring stack, OpenClaw, status pages | Must be reachable; hold live state; low resource cost |
| `on-demand-ai` | ComfyUI, Jupyter, LibreChat (optional) | Heavy GPU workloads; rare use; ~1-2 GB RAM each |
| `on-demand-game` | Crafty Controller + Minecraft server | You play maybe 20h/year |
| `on-demand-optional` | Anything from P4 (n8n, Flowise, Perplexica, code-server, etc.) when deployed | Discretionary use |

**Mechanism:**

Two approaches depending on how fancy you want to be:

### Simple: stop/start manually via Coolify

Coolify UI → service → Stop. Start the same way. Takes ~30 seconds. 

Script wrapper: `scripts/svc.sh`:
```bash
./svc.sh start comfyui
./svc.sh stop comfyui
./svc.sh status
```

Runs `docker compose start/stop` under the hood. No auto-sleep, just you explicitly deciding.

### Fancier: auto-stop when idle

Using Docker's `unless-stopped` restart policy means a manually stopped service stays stopped. A small script — `scripts/idle-reaper.sh` — checks activity and stops idle services:

- ComfyUI: stop if no HTTP request in 30 min
- Jupyter: stop if no notebook kernel active in 2h
- Minecraft: stop if no player online for 10 min (via Crafty API)

Runs hourly via cron. Wake-on-access is manual (send a request → service 502s → you run `./svc.sh start <name>`).

True wake-on-access (like AWS Lambda) is possible with a reverse proxy that spins up containers on 502, but it's over-engineered for this scale. The manual flow is fine.

**Runbook:** [`60-runbooks/on-demand-services.md`](./60-runbooks/on-demand-services.md)

---

# Ongoing maintenance

What you actually need to do manually, and when. Everything that can be automated, is.

## Automated (scripts + cron)

Runs without your involvement on `raccoonnest-main`:

| Frequency | Task | Script / mechanism |
|---|---|---|
| Every 30 min | Uptime Kuma checks each service | Uptime Kuma |
| Every hour | Disk usage alert if >85% | `disk-alert.sh` |
| Every 6h | Homarr auto-discovers new Docker apps | Homarr's native scheduler |
| Nightly | restic backup local + B2 with retention | `backup.sh` |
| Nightly | Coolify's own S3 backup | Coolify native |
| Nightly (04:00) | Unattended security updates (boxes may reboot) | `unattended-upgrades` |
| Nightly (04:00) | Coolify auto-update | Coolify native |
| Weekly (Sunday 04:00) | Docker cleanup (`docker system prune -af`) | cron |
| Weekly (Sunday 05:00) | Trivy CVE scan of all running containers | `trivy-scan.sh` |
| Weekly (Sunday 05:00) | Watchtower pulls new image digests for labeled containers | Watchtower |
| Monthly (1st 06:00) | Lynis host hardening audit | `lynis-audit.sh` |
| Monthly | B2 usage snapshot — warns if approaching plan limit | `maintenance.sh` |
| On reboot | LUKS auto-unlock via keyfile, all services resume | crypttab + Docker restart policies |

Master weekly maintenance script sketch [`examples/scripts/maintenance.sh`](../examples/scripts/maintenance.sh) runs every Sunday and does the pieces above that don't have their own tooling.

## Manual — quarterly (every 3 months)

Calendar reminder — 4 events per year, aligned on 1st of Jan/Apr/Jul/Oct:

| Task | Effort | Runbook |
|---|---|---|
| Full restore test from B2 | 30 min | [`test-restore.md`](./60-runbooks/test-restore.md) |
| Rebuild both Recovery USBs | 45 min | [`recovery-usb-rebuild.md`](./60-runbooks/recovery-usb-rebuild.md) |
| Refresh Vaultwarden cold backup on backpack USB | 10 min | [`bitwarden-cold-backup.md`](./60-runbooks/bitwarden-cold-backup.md) |
| Refresh sealed envelope at home | 10 min | [`succession.md`](./60-runbooks/succession.md) |
| Refresh Aegis/Raivo encrypted TOTP backup on backpack USB | 5 min | [`ssh-key-management.md`](./60-runbooks/ssh-key-management.md) |
| Review guest access registry, revoke stale | 10 min | [`35-guest-access/README.md`](./35-guest-access/README.md) |
| Update hardware inventory docs with any changes | 5 min | — |
| Review Uptime Kuma for flapping monitors, adjust | 10 min | — |
| Review Trivy + Lynis reports | 10 min | — |
| Refresh Ollama models (pull updates, remove stale) | 15 min | — |

Total quarterly: ~2.5 hours. One afternoon per quarter.

## Manual — yearly

| Task | When | Effort |
|---|---|---|
| Major secret rotation per [`secret-rotation.md`](./60-runbooks/secret-rotation.md) | January | 2-3h |
| Recovery drill for Trezor seed (verify seed still works) | January | 30 min |
| Clean dust from both boxes, check fans | April | 30 min |
| Update hardware specs, replace worn UPS batteries if needed | April | 30-90 min |
| Review domain registrations, renew Namecheap | per domain | 5 min |
| Review B2 + Resend + OpenAI billing, make sure scaled right | December | 20 min |
| Major version upgrades: Ubuntu LTS, Coolify major, Forgejo major | as they come | 1-3h each |

## Manual — ad-hoc

- **If ntfy alerts fire:** investigate per [`box-down.md`](./60-runbooks/box-down.md) triage
- **If a service breaks:** check [`box-down.md`](./60-runbooks/box-down.md), then service-specific runbook, write a postmortem
- **If GPU needs upgrade:** [`swap-gpu.md`](./60-runbooks/swap-gpu.md)
- **If new service deployed:** follow [`add-new-service.md`](./60-runbooks/add-new-service.md) checklist
- **New subdomain:** [`add-new-subdomain.md`](./60-runbooks/add-new-subdomain.md)
- **OpenClaw new skill:** vet with Skill Scanner, add to `openclaw-skills.md`

Full maintenance script documentation: [`60-runbooks/ongoing-maintenance.md`](./60-runbooks/ongoing-maintenance.md).

---

# Rate limiting & abuse protection

For public-facing services. Layered: Cloudflare first, then in-app.

## Cloudflare (free tier)

Already active once tunnel is set up:
- **Bot Fight Mode** — blocks known bad bots
- **Basic DDoS mitigation** — L3/L4 always on
- **Security Level: Medium** — challenges suspicious visitors
- **Firewall Rules** — up to 5 free rules; add ones for obvious abuse patterns if they appear (e.g., "deny requests to `/.env`")
- **WAF managed rules** — free tier gets a subset; enable for your primary domain

## Cloudflare (paid tier — not needed)

Skipping. Rate limiting as a Cloudflare product is paid. We do it in-app.

## Per-app rate limiting

**Cal.com** (public booking):
- Cal.com has built-in rate limiting per event type (min notice, max bookings per day, etc.)
- Configure under event settings

**Next.js site** (public):
- Next.js middleware can rate-limit requests by IP using a simple in-memory map
- Example: 100 req/min per IP. Sufficient to stop casual scrapers.
- For anything serious: upstash-ratelimit (free tier) or a small Redis instance

**Forgejo** (public registry / git):
- Forgejo has built-in rate limiting — configure in `app.ini` under `[other.ratelimit]`
- Caps clone operations, API calls

**Public APIs (Ollama via tunnel)**:
- CF Access service token acts as rate-limiting gate (only authorized callers get through)
- Ollama itself doesn't have rate limiting; add a small Caddy sidecar if you want

**Paperless, Vaultwarden, Coolify, etc.**:
- All behind CF Access — already requires email OTP, effectively unattackable from outside

Not much more needed. The only genuinely-public services are the personal site at `<primary-domain>`, the status pages, `calendar-booking.<primary-domain>`, and `mc.<primary-domain>`. Each of those has its own natural rate-limiting either built-in (Cal.com) or via obscurity (Minecraft isn't scraped).

---

# Cost summary

| Item | Monthly | Notes |
|---|---|---|
| Business internet + static IP | €40-60 | Varies by country/ISP |
| Electricity `raccoonnest-main` (~10W, 7 kWh/mo) | €1-2 | — |
| Electricity `raccoonnest-ai-1` (~70W average, ~50 kWh/mo) | €8-12 | — |
| Electricity `raccoonnest-agent` (~10W, if deployed) | €1-2 | — |
| Backblaze B2 (~300-600 GB) | €2-5 | — |
| Domains (primary + optional secondary) | ~€2-3 | Amortized from yearly renewals |
| Cloudflare | €0 | Free tier |
| Tailscale | €0 | Free tier |
| Resend | €0 | Free tier (3,000 sends/mo) |
| GitHub Actions | €0 | Public repos free; private 2,000 min/mo free |
| OpenAI API (OpenClaw + personal) | variable, typical €5-15 | Usage-based |
| **Total ongoing** | **~€55-90** | Before tax treatment |

> **In my implementation.** Internet is Telia Business (€40-60 +VAT) billed to an Estonian OÜ → tax-deductible. Of the ~€55-90 monthly total, roughly €35-50 ends up deductible through the OÜ, so the real after-tax cost is lower.

Compared to equivalent SaaS: Bitwarden Premium (~€1), Immich cloud equivalent (Google One 200GB ~€3), GitHub private repos equivalent (~€4), Cal.com Pro (~€14), Notion/Obsidian Sync (~€10) — we'd be at ~€30+/month in subscriptions before counting LLMs. And that's without local GPU inference.

---

# Risks & mitigations

Tagged by severity. Mitigations in place unless noted.

## Critical (data loss or security breach)

| Risk | Mitigation |
|---|---|
| Total `raccoonnest-main` loss (theft, fire, disk failure) | Recovery USB + B2 backups + GitHub docs → rehydrate in ~1 hour; verified quarterly |
| Vaultwarden compromised | 2FA on master account, emergency kit on paper, quarterly cold backup on backpack USB |
| GitHub account compromised | 2FA + YubiKey + printed recovery codes |
| Crypto wallet compromised | Keys never on RaccoonNest; hardware wallet + seed offsite |
| LUKS passphrase forgotten | restic repo independently keyed; same passphrase also on paper |
| Container compromised + exfil data | Trivy weekly + vnstat + UFW + network isolation for OpenClaw |
| You forget passphrases | Sealed paper envelope at home + backpack USB |

## High (extended outage)

| Risk | Mitigation |
|---|---|
| Main disk fails | Local + B2 backups; swap hardware, restore (~1-3h) |
| Coolify breaks on update | Coolify's own S3 backup; restore. Or plain Docker compose fallback. |
| Cloudflare account compromised | 2FA + YubiKey |
| Tailscale compromised | 2FA + YubiKey; per-device auth; deauth capability |
| ISP outage | Boxes auto-recover; ISP fix (usually hours, not days) |
| Both Recovery USBs corrupt | GitHub + B2 + paper envelope → rehydrate from scratch (~4h) |
| You die or become incapacitated | Succession envelope + trusted person briefed |

## Medium (service disruption)

| Risk | Mitigation |
|---|---|
| `raccoonnest-ai-1` GPU dies | Main keeps running; replace GPU when home |
| Box hangs | Smart plug cycle (P3); AC Power Recovery on first boot attempt |
| Power outage | AC Power Recovery: Always On; P3 UPS adds ~15-30 min margin |
| UPS fails | Smart plug cycle (P3) |
| Domain expires | Namecheap auto-renew + calendar reminder 60 days out |
| Build spike disrupts services | Coolify build caps (2 CPU, 2 GB, 30min); prefer off-platform builds |
| OpenClaw skill malicious | Sandbox + Trivy + allowlist + Cisco Skill Scanner vetting |
| Minecraft runs when not playing | Off by default; toggle on for sessions |
| Coolify abandoned long-term | Apache 2.0 + plain Docker underneath; migrate to plain compose if needed |

## Low (annoyance)

| Risk | Mitigation |
|---|---|
| Static IP changes unexpectedly | CF Tunnel doesn't care; DNS updatable if direct-TCP services affected |
| Cloudflare adds paid-tier requirements | Unlikely; migrate to direct DNS + self-signed + Authelia if ever needed |
| Tailscale blocked in country | CF Tunnel HTTPS still works for public services; internal services unreachable while traveling in such places |
| OpenAI API price changes | Usage cap in OpenAI dashboard; Ollama fallback for OpenClaw |

---

# Documentation guidelines

Rules that keep this repo useful. Full details in [`60-runbooks/doc-discipline.md`](./60-runbooks/doc-discipline.md).

1. **Update docs the same day** you change things. Not tomorrow.
2. **Commit per change, push same day.** Commit messages specific (`paperless: enable OCR for local language` not `updates`).
3. **No secrets in the repo.** `.gitignore` protects; if you accidentally commit one, rotate it.
4. **Date-stamp every doc file.** `**Last updated:** YYYY-MM-DD` at top.
5. **Write for "I have no memory of this."** Future-you at 2 AM in a hotel.
6. **Screenshots for anything visual.** Committed to `plan/assets/screenshots/<service>-<YYYY-MM>/`.
7. **CHANGELOG per change.** Newest-at-top.
8. **ADR for big decisions.** Number, date, context, decision, consequences.
9. **Postmortem for every incident.** Small and honest. Each produces at least one action item.
10. **Syncthing replicates `~/runbook/` to laptop** for offline access. Syncthing folder = repo clone.
11. **Printed copy of the plan + intro at home.** Refresh when the plan changes meaningfully (quarterly or less).

---

# Succession plan

See [`60-runbooks/succession.md`](./60-runbooks/succession.md) for full procedure. Summary:

- Successor (trusted person — partner/sibling/lawyer) knows: there's a sealed envelope at home, the repo at `github.com/timborovkov/raccoon-nest`, and one technical friend to call
- Envelope contains: master passwords, recovery codes, Trezor seed location (or the seed itself if you trust the sealing), BIOS passwords, LUKS passphrases, age private key, enough instructions to recover photos + documents
- Vaultwarden Emergency Access configured for digital path (7-day grace period)
- Envelope refreshed every 6 months
- The intro section of this plan (printed) gives the successor the first thread to pull

---

*End of plan. For change history once things start shipping, see [`../CHANGELOG.md`](../CHANGELOG.md).*
