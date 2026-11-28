# Add the AI host to Coolify

Install Docker and Tailscale on the AI host. The [tailnet policy example](../../examples/tailnet-policy.example.json) lets the main host reach SSH on the AI host.

1. In Coolify, create a server and enter the AI host's Tailscale IPv4 address and port 22. Use the deployment account and Docker permissions supported by the installed Coolify release.
2. Generate a dedicated Coolify SSH key. Add its public key to the deployment account on the AI host. Keep the separate backup and owner keys in place.
3. Validate in Coolify. If it fails, verify the tailnet grant, OpenSSH key and effective account permissions. Verify new host key fingerprints at the console after a host replacement.
4. Deploy a temporary app with a loopback port. Confirm it starts on the AI host and responds there, then delete it.
5. Point GPU workloads at this destination. Check the saved server IP and revalidate after a device replacement.

[Coolify server security guide](https://coolify.io/docs/knowledge-base/how-to/secure-your-server)
