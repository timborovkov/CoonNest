# Architecture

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

Raccoon Nest is a two-host home lab. `raccoonnest-main` stays on for personal infrastructure. `raccoonnest-ai-1` provides GPU capacity when needed. Tailscale is the private network for both.

```text
Owner devices ───── Tailscale ───── raccoonnest-main
                       │                 │
                       │                 ├── encrypted data drive
                       │                 └── restic → USB + Backblaze B2
                       │
                       └────────── raccoonnest-ai-1
                                         └── GPU, models and notebooks

Public visitors ─── Cloudflare Tunnel ── main: Coolify public web apps
Local recovery ──── LAN SSH or physical console
```

| Host | Role | Baseline |
| --- | --- | --- |
| [Main](10-hardware/raccoonnest-main.md) | Coolify, photos, files, vault, Git, documents, monitoring | Ubuntu Server 24.04 LTS, mini PC, encrypted data SSD and USB backup |
| [AI](10-hardware/raccoonnest-ai-1.md) | Ollama, chat UIs, image generation, speech and notebooks | Ubuntu Server 24.04 LTS, NVIDIA GPU and encrypted data SSD |

Coolify manages workloads on both hosts over OpenSSH. Build public images off-host and pull them onto the servers. Use GHCR for builds that run outside the tailnet. The private Forgejo registry serves clients with tailnet access.

## Access

- Use MagicDNS and Tailscale grants for SSH and direct service access. Deploy private web apps through the Coolify proxy on either host.
- Choose a public Coolify hostname on main to publish a web app through the shared Cloudflare Tunnel. Cloudflare also handles DNS and optional email forwarding.
- Run Minecraft for invited players over Tailscale when needed. A static public IP is optional for unrelated work that requires IP allowlisting.
- Keep a LAN SSH or console recovery path and a copy of the recovery material offline.

The [network reference](40-network.md) defines how to connect. The [port registry](30-services/ports.md) lists the endpoints.

## Rollout

### Phase 2: Assemble hardware

Use the [hardware inventory](10-hardware/), [pre-install checklist](20-setup/pre-install-checklist.md) and [BIOS settings](20-setup/bios-settings.md) to assemble each host. Verify the disk identities, Ethernet, boot order and power recovery before installing Ubuntu. Reserve LAN addresses for both hosts on the router.

### P1: Main host and recovery

1. Follow the [main host setup](60-runbooks/full-setup-main.md), [Tailscale setup](60-runbooks/tailscale-setup.md) and [Coolify setup](60-runbooks/coolify-setup.md).
2. Configure [backups](60-runbooks/backups-setup.md) and do a [test restore](60-runbooks/test-restore.md) before migrating data. Keep the restic password, encryption material and identity-provider recovery codes offline. See the [credential inventory](50-credentials.md).
3. Bring up Vaultwarden, Immich and Syncthing. Add Forgejo, Paperless and monitoring as needed. The [runbook index](60-runbooks/) has service-specific procedures.
4. Configure [Coolify web routes](60-runbooks/coolify-ingress.md) once to deploy private and public apps by hostname.

Verify SSH from a trusted device on cellular and from the recovery LAN. Verify that private ports fail from an unauthorized device. Restore a sample file from each backup destination.

### P2: AI host

Follow the [AI host setup](60-runbooks/full-setup-ai.md), [Coolify server setup](60-runbooks/add-coolify-server.md) and [AI services guide](60-runbooks/ai-services-setup.md). Bring up Ollama and one chat client before adding the rest.

Verify GPU use, one inference request over the tailnet and an AI-host backup restore. Record any service that must stay up when the GPU host is shut down.

### Optional work

| When needed | Runbook |
| --- | --- |
| Isolated personal agent after the AI host works | [OpenClaw](60-runbooks/openclaw-setup.md) |
| Power protection and remote restart | [UPS and smart plugs](60-runbooks/ups-smartplug-setup.md) |
| Portable recovery material | [Recovery USB](60-runbooks/recovery-usb-build.md), [succession](60-runbooks/succession.md) |
| Game night and guest services | [Minecraft](60-runbooks/minecraft-toggle.md), [guest access](35-guest-access/) |
| Personal portfolio tracking | [Rotki decision](70-decisions/004-rotki-for-crypto-portfolio-tracking.md) and [hardware wallet handling](60-runbooks/crypto-wallet-safety.md) |

## On-demand vs always-on services

Keep the main host, backups and the monitoring you rely on up. Start GPU workloads and Minecraft when needed. See [on-demand services](60-runbooks/on-demand-services.md) for manual and automated stop/start.

## Recovery

- [Host unreachable](60-runbooks/box-down.md)
- [Restore service data](60-runbooks/restore-from-backup.md)
- [Replace main](60-runbooks/replace-raccoonnest-main.md) or [replace AI](60-runbooks/replace-raccoonnest-ai.md)
- [Ongoing maintenance](60-runbooks/ongoing-maintenance.md)
