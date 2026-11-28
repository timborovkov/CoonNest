# Set up Vaultwarden

Deploy the [Vaultwarden Compose example](../../examples/compose-templates/vaultwarden.yml) on main. Set `NEST_MAIN_FQDN` to its full MagicDNS name, create the persistent data directory and generate a strong admin token. Keep the initial credentials and offline recovery material available independently of Vaultwarden.

```bash
sudo tailscale serve --bg --https=8100 http://127.0.0.1:8100
```

1. Allow the first account long enough to create it from an owner device. Then disable open signups, redeploy and verify signups are closed. Enable account 2FA and keep the recovery code offline.
2. Point each Bitwarden client at `https://raccoonnest-main.<tailnet>.ts.net:8100`. Test login and test-item sync on a second device over the tailnet. Verify the same URL fails from a device without access.
3. Set up provider email or push only if needed and verify the features you enable.
4. Back up the persistent data and test a restore. Keep a separate [encrypted vault export](bitwarden-cold-backup.md) for recovery if the server or tailnet is down.

See [password migration](bitwarden-migration.md) for importing from Chrome or Keychain.
