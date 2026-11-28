# Set up Tailscale

Keep a console or an open LAN SSH session while changing network access. Install Tailscale on your laptop and phone first. Use your own identity with MFA and keep its recovery codes offline.

## Enroll the servers

1. Enable MagicDNS in Tailscale's DNS settings. Enable HTTPS certificates if using Serve. The certificate logs will contain the full hostnames.
2. Adapt the [example policy](../../examples/tailnet-policy.example.json). Replace `owner@example.com` in the group and test. Save a copy of the current policy first. Merge on a shared tailnet and remove any broad existing rule that would still allow access to the Raccoon Nest tags. Grants are additive.
3. Create a separate short-lived, single-use auth key for each server with its matching tag. Follow the [Linux install instructions](https://tailscale.com/docs/install/linux), then enroll each server from its console. Supply the auth key through a protected file, or enroll interactively and assign the tag in the admin console.

   ```bash
   sudo tailscale up --hostname=raccoonnest-main
   tailscale ip -4
   tailscale status
   ```

   Use `raccoonnest-ai-1` for the AI host. With a key file, pass `--auth-key=file:/path/to/key` to `tailscale up` and remove the file after enrollment. Check the tag and DNS name in the admin console. If upgrading a host that already uses Tailscale SSH, verify LAN key login before running `sudo tailscale set --ssh=false` on that host.

4. From a trusted device away from the LAN, connect with `ssh <linux-user>@raccoonnest-main`. Repeat on the AI host. Verify Coolify and backups can use their own OpenSSH credentials from main to AI.

## Add a private service

For a Coolify web app, use [automatic web routing](coolify-ingress.md). Use the direct listener below for standalone apps, raw TCP, or services that need a separate Tailscale grant.

Bind a Docker HTTP origin to loopback, for example `127.0.0.1:8100:80` for Vaultwarden. Confirm the origin responds locally before creating its listener.

```bash
sudo tailscale serve --bg --https=8100 http://127.0.0.1:8100
sudo tailscale serve status
```

Use the URL printed by Serve as the application base URL. For raw TCP services such as Forgejo SSH use `sudo tailscale serve --bg --tcp=2222 tcp://127.0.0.1:2222`. Keep the service's own login, keys or game allowlist in place. Leave Funnel disabled. Remove an individual listener with the matching flag and `off`, for example `sudo tailscale serve --https=8100 off`.

## Verify

- From an owner device on cellular, check the Serve URL and sign in. Where applicable, test WebSockets or native client sync.
- From a tailnet device or identity without a grant, test the same port and confirm it fails. Recheck from a LAN device with Tailscale disconnected to catch unintended Docker publishing.
- Reboot and check `tailscale serve status`, `docker ps` and client access again.
- Save the listener commands with the offline recovery material. A replacement host must be enrolled and its listeners recreated.

[Tailscale Serve](https://tailscale.com/docs/reference/tailscale-cli/serve) · [Tailnet policy syntax](https://tailscale.com/docs/reference/syntax/policy-file)
