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
  @%+    +#%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%#*.   -#@  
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

# RaccoonNest

**A multi-purpose home cloud — personal infrastructure, local AI, and a place to tinker.**

By **Tim Borovkov** · [timb.dev](https://timb.dev) · 2026

---

> ### 🦝 What this repo is (and isn't) — read first
>
> This is my personal home cloud project. I'm building it over 2026 in steps, in public.
>
> **Today this repo is just [the plan](./plan/)** — prioritized, step-by-step implementation guides, runbooks, architecture notes, failsafe procedures, shopping lists. Written as I figure things out.
>
> **Over the year it will grow into the full thing** — the configs, bootstrap scripts, compose templates, and real operational docs needed to actually build and run it. As each phase ships on real hardware, the matching artifacts get promoted out of [`examples/`](./examples/), and post-implementation writeups land in [`docs/`](./docs/) (empty today — see the folder's README for what goes there).
>
> **The end state:** anyone should be able to fork this repo and use it as a template to build their own home cloud. That's the goal.
>
> **Work in progress.** Follow along at [@timborovkov](https://twitter.com/timborovkov) on X.

---

## What is this

RaccoonNest is my home server setup. Two-to-three small boxes, always on, accessible from anywhere via Tailscale + Cloudflare Tunnel, fully recoverable from a USB stick.

It will run:

- 📸 **Personal photo & video backup** — Immich
- 📁 **Personal file sync** — Syncthing
- 🔒 **Personal VPN** — Tailscale (mesh VPN onto your own network)
- 🌐 **Public hosting** — a personal site + subdomains, via Cloudflare Tunnel
- ✉️ **Catch-all email forwarding** — your domains → your real inbox (Cloudflare Email Routing)
- 🧠 **Local LLMs** — Ollama (Llama, Qwen, gpt-oss), Open WebUI, LibreChat
- 🎨 **Image & voice models** — ComfyUI, Whisper, Kokoro TTS
- 🤖 **Personal AI agent** — OpenClaw on Telegram (sandboxed skills)
- 💻 **Self-hosted Git + container registry** — Forgejo
- 📅 **Calendar booking** — Cal.com
- 🧾 **Receipt bucket** — Paperless-ngx
- 🔐 **Password manager** — self-hosted Vaultwarden
- 💰 **Crypto portfolio (read-only)** — Rotki (Trezor Safe 3 for keys, never on RaccoonNest)
- 🎮 **Minecraft server** — toggleable
- 🦝 **A small ASCII raccoon, in many places**

## Architecture

```
                       Internet
                          │
            ┌─────────────┴─────────────┐
       Cloudflare                  Business ISP
       (Tunnel + Access +            Static public IPv4
        Email Routing)
            │                           │
            └─────────────┬─────────────┘
                          │
                     Home router
                          │
            ┌──────────┬──┴──┬───────────┐
      raccoonnest-main (ai-1) (agent?)
       Mini PC     GPU    optional
                   desktop 3rd box
            │      │       │
            └── Tailscale ─┘
```

## Live status

Eventually, each box will expose a public status page with uptime + health. Nothing's deployed yet — see [`examples/status-page/`](./examples/status-page/) for the sketch.

## Getting started

Start with [`plan/README.md`](./plan/README.md) — it's the table of contents for the whole build, in the order I plan to execute it.

You probably shouldn't follow this literally — it's tuned to my situation (EU, specific apps, specific domains, specific identity, …). But it's licensed permissively if you want to adapt it, and maybe build your home cloud with mine as a template to guide you.

## Why "RaccoonNest"?

Short for "Raccoon Nest." The raccoon is the project mascot — opportunistic, scrappy, lives in your attic and figures out how to get into things. Fits the homelab vibe.

## Repo structure

```
RaccoonNest/
├── README.md                        (this file)
├── CHANGELOG.md                     (placeholder — nothing shipped yet)
├── LICENSE                          MIT
├── plan/                            The pre-implementation plan — start here
│   ├── README.md                    Plan TOC + reading order
│   ├── 00-architecture.md           THE plan
│   ├── 10-hardware/                 Per-box hardware inventory
│   ├── 20-setup/                    Pre-install notes
│   ├── 30-services/                 Service + port registry
│   ├── 35-guest-access/             How to grant friends access
│   ├── 40-network.md                Network topology
│   ├── 50-credentials.md            How secrets are stored (no actual secrets)
│   ├── 60-runbooks/                 Operational procedures (pre-build form)
│   ├── 70-decisions/                ADRs
│   └── 80-postmortems/              Incident postmortem template
├── docs/                            Post-implementation docs — empty today, fills as things ship
├── examples/                        Unverified sketches of configs, scripts, compose files
└── ascii/                           Raccoon art, motd templates
```

The distinction between `plan/` and `docs/` is deliberate: `plan/` is what I *intend* to do and the guides I wrote before touching hardware; `docs/` is what I *actually did* and how things really work post-build (setup guides, workflows, troubleshooting notes, configuration references that reflect the deployed system, not the imagined one).

## Stack at a glance

| Layer | Choice |
|---|---|
| OS | Ubuntu Server 24.04 LTS |
| Containers | Docker + Coolify (multi-server) |
| VPN | Tailscale |
| Public ingress | Cloudflare Tunnel + Cloudflare Access |
| Email (inbound) | Cloudflare Email Routing (catch-all → real inbox) |
| Email (outbound) | Resend |
| Storage encryption | LUKS + dedicated vault SSD |
| Backups | restic → local USB + Backblaze B2; Coolify S3 backups in parallel |
| Monitoring | Beszel + Uptime Kuma + Dozzle + Scrutiny + ntfy + Resend |
| Security scanning | Trivy + Lynis |
| Password manager | Self-hosted Vaultwarden |
| LLM runtime | Ollama |
| LLM UI | Open WebUI + LibreChat |
| Image gen | ComfyUI |
| STT / TTS | Whisper / Kokoro |
| Personal agent | OpenClaw (sandboxed) |
| Git + Registry | Forgejo |
| Calendar | Cal.com |
| Receipts | Paperless-ngx |
| Crypto tracking | Rotki + Trezor Safe 3 (wallet never touches RaccoonNest) |
| Build pipeline | GitHub Actions → GHCR / Forgejo → Coolify pull |

## Secrets

No secrets in this repo. They will live in:
- **Vaultwarden** ([dani-garcia/vaultwarden](https://github.com/dani-garcia/vaultwarden)) — primary, self-hosted at `vault.<your-domain>`
- **VeraCrypt-encrypted USB** carried in a backpack — cold backup (KeePassXC `.kdbx`)
- **Sealed paper envelope at home** — master keys for the above

Bootstrap scripts will reference `${VAR}` placeholders and decrypt at runtime with `age`. See [`plan/50-credentials.md`](./plan/50-credentials.md) for the full inventory.

## License

MIT. See [LICENSE](./LICENSE).

## Contact

[tim@timb.dev](mailto:tim@timb.dev) · [timb.dev](https://timb.dev) · [github.com/timborovkov](https://github.com/timborovkov)
