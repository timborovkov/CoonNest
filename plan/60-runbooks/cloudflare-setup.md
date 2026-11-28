# Set up public web and DNS

Cloudflare is the public edge for the personal site and booking page. Bring up [Tailscale](tailscale-setup.md) and the public app origins before adding routes. Use the `cf` CLI for Cloudflare account operations and `cloudflared` for the connector running on the main host.

## DNS and mail

1. Before changing delegation, inventory the current records and preserve anything that serves live traffic, including mail. After creating or importing the zone, compare its records with that inventory. Change the nameservers at the registrar to the pair Cloudflare assigns.
2. Verify delegation with `dig NS <primary-domain>` and inspect records with `cf dns records list --zone "<primary-domain>"`. Repeat for a secondary zone if used.
3. If using Cloudflare Email Routing, verify the forwarding inbox and confirm the new MX records are intentional before switching mail over. Test forwarding from a separate mail account.
4. For outbound mail with Resend, use the DNS records Resend supplies for its sending domain. Publish one SPF record per hostname. Verify SPF, DKIM and DMARC against the actual mail headers.
5. If using a secondary domain, configure its HTTPS redirect to the primary site and test both the apex and `www`.

## Tunnel

1. Create a managed tunnel for the public apps. Use `cf cli search "create Cloudflare Tunnel"` and `cf cli search "update remotely managed tunnel ingress configuration"` for the installed CLI's command and flags. Enroll the main host's `cloudflared` connector with the tunnel token. Store the token in the credential vault and keep it out of command history and the repo.
2. Configure only the public hostnames you use. Verify the loopback origin from the connector host before routing to it.

   | Public name | Origin on main |
   | --- | --- |
   | `<primary-domain>` | `http://127.0.0.1:3010` |
   | `calendar-booking.<primary-domain>` | `http://127.0.0.1:3020` |

3. Add the proxied DNS records pointing to the tunnel and a final ingress rule returning 404. Review the effective rules with `cf tunnels config get` using the tunnel ID and account options for your installation. Keep the router's inbound forwards closed.
4. From a device outside the tailnet, open the site and a booking page. Check that private endpoints have no tunnel routes. If recovering the connector, reuse the existing tunnel and verify the same routes after restarting it.

[Cloudflare Tunnel setup](https://developers.cloudflare.com/cloudflare-one/networks/connectors/cloudflare-tunnel/get-started/)
