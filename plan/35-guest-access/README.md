# Guest access

Give each guest access to the port they need. TCP 443 on a Coolify host includes all of that host’s private web routes. For single-app isolation, use a separate listener or a dedicated host and keep the app’s own login enabled. A Minecraft invite should grant the game port. A Git collaborator also needs a Forgejo account or deploy key with access to the right repository.

## Add a guest

1. Invite the person using their own Tailscale identity. Put them in a group for the service or grant the verified identity access directly.
2. Add the grant to the tailnet policy. For Minecraft, use the main host tag with TCP 25565. For Forgejo, grant HTTPS 7000 for web and registry or TCP 2222 for SSH, as needed. Keep the main and AI admin ports restricted to the owner.
3. Add a policy test for the guest that accepts the selected port and denies port 22 and another private service. The [example policy](../../examples/tailnet-policy.example.json) shows the test format.
4. Have the guest connect from their own device. Verify that the intended service works and an unrelated dashboard fails. For clients outside the tailnet, share an intentionally public page or use a dedicated shared node for the one service.

## Remove a guest

Remove the grant or group membership and revoke their application account, key or Minecraft allowlist entry. Remove the tailnet membership too if they have no other access. Recheck access with the policy tests.

[Tailscale device sharing](https://tailscale.com/docs/features/sharing) · [Tailnet grants](https://tailscale.com/docs/reference/syntax/grants)
