# Service ports

Coolify web apps use their [app domains](../60-runbooks/add-new-subdomain.md) on port 443. Direct private HTTPS and TCP endpoints use the host's MagicDNS name. For HTTPS, use the full `<host>.<tailnet>.ts.net` name. Serve listeners and their loopback origins can use the same port number because Serve accepts traffic on the tailnet. Apply only the listeners for services you deploy.

## Main host

| Service | Origin port | Access |
| --- | ---: | --- |
| OpenSSH | 22 | LAN recovery and tailnet |
| Forgejo SSH | 2222 | Serve TCP 2222 |
| Immich | 2283 | Serve HTTPS 2283 |
| Homepage | 3000 | Serve HTTPS 3000 |
| Coolify app proxy | 8443 | Serve TCP 443 to Traefik HTTPS |
| Coolify public listener | 8081 | Cloudflare Tunnel to loopback |
| Personal site and Cal.com | 3000 in each container | Public Coolify domains |
| OpenClaw | 3030 | Serve HTTPS 3030 if its UI is enabled |
| Host status | 3050 | Serve HTTPS 3050, optional |
| Paperless | 4010 | Serve HTTPS 4010 |
| Rotki | 4030 | Serve HTTPS 4030 |
| Coolify | 8000, 6001, 6002 | Serve TCP for dashboard, realtime and terminal |
| Forgejo web and registry | 7000 | Serve HTTPS 7000 |
| Homarr | 7575 | Serve HTTPS 7575, optional alternative dashboard |
| Beszel | 8090 | Serve HTTPS 8090 |
| Uptime Kuma | 8091 | Serve HTTPS 8091 |
| Dozzle | 8092 | Serve HTTPS 8092 |
| Scrutiny | 8093 | Serve HTTPS 8093 |
| Vaultwarden | 8100 | Serve HTTPS 8100 |
| Crafty Controller | 8123 | Serve HTTPS 8123 with a local HTTPS origin |
| Syncthing UI | 8384 | Serve HTTPS 8384 |
| Minecraft Java | 25565 | Serve TCP 25565 for invited players |

Syncthing data transport is separate from the UI. If using direct tailnet sync, bind its TCP origin to loopback on port 22000 and add a Serve TCP listener and grant that port to devices that sync. Otherwise use Syncthing's configured relay transport.

## AI host

| Service | Origin port | Access |
| --- | ---: | --- |
| OpenSSH | 22 | LAN recovery and tailnet |
| Coolify app proxy | 8443 | Serve TCP 443 to Traefik HTTPS |
| Open WebUI | 3001 | Serve HTTPS 3001 |
| Host status | 3050 | Serve HTTPS 3050, optional |
| LibreChat | 3081 | Serve HTTPS 3081 |
| ComfyUI | 8188 | Serve HTTPS 8188 |
| Kokoro | 8880 | Serve HTTPS 8880 |
| Jupyter | 8888 | Serve HTTPS 8888 with Jupyter token |
| Whisper | 9000 | Serve HTTPS 9000 |
| Ollama | 11434 | Serve HTTPS 11435 to the local API. Explicit local Docker access for chat UIs. |

Check this registry and the host's actual listeners before reserving a port. Add a narrow Tailscale grant and test reachability from allowed and denied devices. [Tailscale setup](../60-runbooks/tailscale-setup.md) · [Add a service](../60-runbooks/add-new-service.md)
