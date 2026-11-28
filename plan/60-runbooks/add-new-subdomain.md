# Give a service an address

Use the [port registry](../30-services/ports.md) when choosing an endpoint.

- **Private web app.** Bind the origin to loopback, add a Tailscale Serve HTTPS listener and use the full MagicDNS name with the app port. Grant access to the intended users and test both sides of the grant. See [Tailscale setup](tailscale-setup.md).
- **Private TCP service.** Bind the origin to loopback and add a Serve TCP listener. Grant its specific port and keep application authentication enabled. See [Forgejo](forgejo-setup.md) or [Minecraft](minecraft-toggle.md).
- **Public web app.** Add the intended hostname to the Cloudflare Tunnel, with a loopback origin and application authentication if it has accounts. Test from outside the tailnet. See [Cloudflare setup](cloudflare-setup.md).

When retiring a service, remove its listener or tunnel route, revoke its grant and remove any public DNS record.
