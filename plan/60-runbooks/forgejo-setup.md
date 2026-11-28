# Set up Forgejo

Deploy the [Forgejo Compose example](../../examples/compose-templates/forgejo.yml) on main. Set `NEST_MAIN_FQDN` to its full MagicDNS name. Keep Forgejo's data and Postgres data on the mounted data drive and include them in [backups](backups-setup.md).

```bash
sudo tailscale serve --bg --https=7000 http://127.0.0.1:7000
sudo tailscale serve --bg --tcp=2222 tcp://127.0.0.1:2222
```

Create the first admin from the owner device at `https://raccoonnest-main.<tailnet>.ts.net:7000`. If registration is disabled before the first account exists, create an admin by following Forgejo's CLI procedure. Keep open registration disabled afterwards and enable 2FA on the admin account.

## Git and the registry

- Add a public key to your Forgejo account and test `ssh -T -p 2222 git@raccoonnest-main.<tailnet>.ts.net`.
- Clone a private repository with `ssh://git@raccoonnest-main.<tailnet>.ts.net:2222/<owner>/<repo>.git`. Test a commit and push over SSH.
- Log in to the registry at `raccoonnest-main.<tailnet>.ts.net:7000` using a Forgejo token. Push an image, then pull it from a second allowed device using a read-only token.

Use a dedicated app account or deploy key for automation. An off-tailnet builder can publish to GHCR while the private registry serves tailnet clients. See [guest access](../35-guest-access/) for restricted collaborators.
