# Network

Tailscale grants control private access. The router has no inbound forwards for Raccoon Nest. Use a stable wired LAN connection, and reserve a DHCP address for each server so LAN recovery still works during a tailnet outage.

| Path | Clients | Services |
| --- | --- | --- |
| Tailscale | Owner devices, approved hosts and limited guests | OpenSSH, private apps, AI APIs, Forgejo and Minecraft |
| Cloudflare Tunnel | Public browsers | Personal site and booking page |
| LAN or console | Local operator | OpenSSH from a trusted LAN or keyboard and monitor |

An ISP static address is optional. Keep it if an outside system requires source-IP allowlisting. Neither the private tailnet nor the public tunnel depends on it.

## Tailnet names and access

Use MagicDNS hostnames `raccoonnest-main` and `raccoonnest-ai-1`. For HTTPS, use `<host>.<tailnet>.ts.net` and the port in the [service registry](30-services/ports.md). MagicDNS provides one name per host. Separate app names require a separate DNS or service configuration.

Owner devices use the owner's Tailscale identity. Tag the servers separately so a grant can distinguish the two. Keep standard OpenSSH with key authentication on port 22. Coolify and backup jobs also use OpenSSH, with separate keys.

Private HTTP containers publish their origins on `127.0.0.1`. Use Tailscale Serve to terminate TLS and forward to each origin. Forgejo SSH and Minecraft use Tailscale Serve TCP forwarding. Coolify uses loopback origins with tailnet TCP forwarders for its dashboard and realtime ports.

See the [setup runbook](60-runbooks/tailscale-setup.md) for enrollment, examples and verification.

## Router, host and container firewalls

- Keep router forwards closed, including IPv6 pinholes, and turn off automatic port mapping on the home router.
- Default-deny unsolicited LAN traffic on each host, allowing key-based OpenSSH from the trusted LAN subnet. Keep the local recovery route available while changing network policy.
- Review actual Docker port mappings. Docker's published ports can bypass UFW. Use loopback binds for app origins. Use Docker 28 or newer for loopback-only publishing.
- Keep database and cache ports inside their container networks. Avoid exposing a private service through the Coolify proxy or through public DNS.

## Public ingress

The main host's `cloudflared` connector runs outbound to Cloudflare. Its route list contains only approved public apps. Configure public HTTP origins on loopback and verify each route from an off-tailnet device. Keep the actual route list and sanitized recovery notes with the deployed documentation. [Cloudflare setup](60-runbooks/cloudflare-setup.md)

## Recovery

If the tailnet is down, use the reserved LAN address or a physical console. After replacing a node, check its tags, DNS name and actual Tailscale IP, recreate its Serve listeners and update IP-based references such as the Coolify destination. Repeat the owner and unauthorized-device checks before calling the replacement complete.
