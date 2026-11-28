# Set up public web and DNS

Cloudflare is the public edge for Coolify web apps on main. Set up the [Coolify public listener](coolify-ingress.md) before pointing the tunnel at it. Use the `cf` CLI for Cloudflare account operations and `cloudflared` for the connector running on the main host.

## DNS and mail

1. Before changing delegation, inventory the current records and preserve anything that serves live traffic, including mail. After creating or importing the zone, compare its records with that inventory. Change the nameservers at the registrar to the pair Cloudflare assigns.
2. Verify delegation with `dig NS <primary-domain>` and inspect records with `cf dns records list --zone "<primary-domain>"`. Repeat for a secondary zone if used.
3. If using Cloudflare Email Routing, verify the forwarding inbox and confirm the new MX records are intentional before switching mail over. Test forwarding from a separate mail account.
4. For outbound mail with Resend, use the DNS records Resend supplies for its sending domain. Publish one SPF record per hostname. Verify SPF, DKIM and DMARC against the actual mail headers.
5. If using a secondary domain, configure its HTTPS redirect to the primary site and test both the apex and `www`.

## Tunnel

1. Create a remotely managed tunnel. Use `cf cli search "create Cloudflare Tunnel"` and enroll the main host's `cloudflared` connector with the tunnel token. Store the token in the credential vault.
2. Copy [tunnel-ingress.example.json](../../examples/coolify-ingress/tunnel-ingress.example.json) locally as `tunnel-ingress.json`. Replace `example.com` with your zone and remove the apex rule if unneeded. If reusing a tunnel, review `cf tunnels config get "$TUNNEL_ID"` and preserve its other intended routes and settings. Keep the catch-all 404 last and preserve the original Host header on the wildcard route.
3. For a dedicated tunnel, preview and apply the ingress list with the authenticated profile for its account:

   ```bash
   tunnel_body="$(jq -c '{config: {ingress: .}}' tunnel-ingress.json)"
   cf tunnels config update "$TUNNEL_ID" --body "$tunnel_body" --dry-run
   cf tunnels config update "$TUNNEL_ID" --body "$tunnel_body"
   ```

4. Add the proxied wildcard CNAME from the [DNS table](coolify-ingress.md#prepare-dns). Include the apex CNAME only if routing the apex. Confirm HTTPS at the edge and redirect HTTP to HTTPS for the public namespace. Verify the public app from outside the tailnet and the private hostname from an authorized device.

Use the saved tunnel configuration to recover the connector. New app hostnames in the existing wildcard are configured in Coolify.

[Cloudflare Tunnel routing](https://developers.cloudflare.com/tunnel/concepts/routing/) · [Cloudflare Universal SSL](https://developers.cloudflare.com/ssl/edge-certificates/universal-ssl/)
