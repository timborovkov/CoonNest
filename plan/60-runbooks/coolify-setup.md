# Configure Coolify

Install self-hosted Coolify on the main server. Restrict the dashboard and realtime ports before onboarding users. Keep a console or LAN SSH session open during setup.

## Put the dashboard on the tailnet

On current releases with Reverb, merge this override into `/data/coolify/source/docker-compose.custom.yml` using the [Coolify override procedure](https://coolify.io/docs/core/instance-management/environment-variables). Check the [Reverb migration guide](https://coolify.io/docs/core/instance-management/reverb-migration) for older installs. `!override` replaces the public mappings.

```yaml
services:
  coolify:
    ports: !override
      - "127.0.0.1:8000:8080"
      - "127.0.0.1:6001:6001"
      - "127.0.0.1:6002:6002"
```

Recreate Coolify using the documented Compose command. Confirm the three host ports shown by `docker ps` are bound to loopback. On the main host:

```bash
sudo tailscale serve --bg --tcp=8000 tcp://127.0.0.1:8000
sudo tailscale serve --bg --tcp=6001 tcp://127.0.0.1:6001
sudo tailscale serve --bg --tcp=6002 tcp://127.0.0.1:6002
```

Open `http://raccoonnest-main.<tailnet>.ts.net:8000` from an owner device. The connection is encrypted by Tailscale. Complete first-run setup, enable 2FA or a passkey and verify deployment logs and the web terminal. Confirm the dashboard and realtime ports are unreachable from a LAN address.

## App domains

Follow [automatic web routing](coolify-ingress.md) when you’re ready to deploy apps. After setup, use the app’s domain to choose private or public access.

## Destinations, backups and deploys

- Verify the local destination, then [add the AI server](add-coolify-server.md) using its Tailscale IP and a dedicated OpenSSH key.
- Configure instance database backups and per-resource backups separately. Test the configured S3 destination and verify a restore. [Backup setup](backups-setup.md)
- Enable notifications for failures and test delivery. Save the instance backup credentials somewhere recoverable offline.
- Build images off-host. Run deploys manually or use a trusted tailnet-connected runner with a scoped deployment token. Public Git webhooks cannot reach this dashboard.
- After a Coolify update, verify the override is active and port bindings still match the plan.

[Coolify server security guide](https://coolify.io/docs/knowledge-base/how-to/secure-your-server)
