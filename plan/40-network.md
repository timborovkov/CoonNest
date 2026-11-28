# Network

Tailscale grants control private access. The router has no inbound forwards for Raccoon Nest. Use a stable wired LAN connection, and reserve a DHCP address for each server so LAN recovery still works during a tailnet outage.

| Path | Clients | Services |
| --- | --- | --- |
| Tailscale | Owner devices, approved hosts and limited guests | OpenSSH, private apps, AI APIs, Forgejo and Minecraft |
| Cloudflare Tunnel | Public browsers | Public Coolify web apps on main |
| LAN or console | Local operator | OpenSSH from a trusted LAN or keyboard and monitor |

An ISP static address is optional. Keep it if an outside system requires source-IP allowlisting. Neither the private tailnet nor the public tunnel depends on it.

## Tailnet names and access

Use MagicDNS hostnames `raccoonnest-main` and `raccoonnest-ai-1` for SSH and direct listeners. Private Coolify web apps use wildcard DNS and HTTPS on the host’s tailnet address.

Owner devices use the owner's Tailscale identity. Tag the servers separately so a grant can distinguish the two. Keep standard OpenSSH with key authentication on port 22. Coolify and backup jobs also use OpenSSH, with separate keys.

Coolify assigns private web routes under `*.home.<zone>` on main and `*.ai.home.<zone>` on AI. A single Serve TCP forwarder on each host hands port 443 to the local Coolify proxy, which terminates TLS. Direct app origins use loopback with port-specific Serve listeners where the [service registry](30-services/ports.md) calls for them.

See the [setup runbook](60-runbooks/tailscale-setup.md) for enrollment, examples and verification.

## Router, host and container firewalls

- Keep router forwards closed, including IPv6 pinholes, and turn off automatic port mapping on the home router.
- Default-deny unsolicited LAN traffic on each host, allowing key-based OpenSSH from the trusted LAN subnet. Keep the local recovery route available while changing network policy.
- Review actual Docker port mappings. Docker's published ports can bypass UFW. Use loopback binds for app origins. Use Docker 28 or newer for loopback-only publishing.
- Keep database and cache ports inside their container networks. Avoid exposing a private service through the Coolify proxy or through public DNS.

## Public ingress

The main host's `cloudflared` connector sends public wildcard traffic to a separate loopback listener on port 8081. That listener accepts public hostnames and filters out the private namespaces. Coolify creates each app’s route from its domain. [One-time ingress setup](60-runbooks/coolify-ingress.md)

## Recovery

If the tailnet is down, use the reserved LAN address or a physical console. After replacing a node, check its tags, DNS name and actual Tailscale IP, restore its proxy config and Serve listeners, then update its private wildcard A record and other IP-based references such as the Coolify destination. Repeat the owner and unauthorized-device checks before calling the replacement complete.
