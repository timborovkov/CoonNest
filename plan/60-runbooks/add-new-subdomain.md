# Give a Coolify app an address

Complete [the one-time ingress setup](coolify-ingress.md) first. Then pick the hostname in the app's **Domains** field and deploy.

| Access | Destination | Domain to enter |
| --- | --- | --- |
| Private over Tailscale | Main | `https://<app>.home.<zone>:<container-port>` |
| Private over Tailscale | AI | `https://<app>.ai.home.<zone>:<container-port>` |
| Public over Cloudflare Tunnel | Main | `https://<app>.<zone>:<container-port>` |

Coolify configures the app route on deploy. The browsers connect on port 443. Point DNS and the tunnel at the shared listeners during initial setup. Keep host port mappings empty for apps using the proxy.

To change access, replace the old domain in Coolify, update the app's base URL and OAuth callbacks if it has them, then redeploy. Test both addresses. Enable app authentication where needed before giving it a public name.

For raw TCP services, use a [port-specific Tailscale listener](tailscale-setup.md#add-a-private-service) with a matching grant. See [Forgejo](forgejo-setup.md) and [Minecraft](minecraft-toggle.md). For a public hostname outside the configured wildcard, add a DNS record and a tunnel rule after extending the public listener's hostname rule and TLS coverage.
