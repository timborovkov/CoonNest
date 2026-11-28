# Set up OpenClaw

OpenClaw is optional. Start with one account and one Telegram chat. Use a separate host or VM when you need stronger isolation. Follow the [upstream deployment guide](https://docs.openclaw.ai/install/docker) for the release you use to onboard the gateway, then adapt the [Compose example](../../examples/compose-templates/openclaw.yml).

Set `OPENCLAW_IMAGE` to the reviewed release image. Prepare the state and workspace directories for UID 1000 and keep the onboarded config in the state directory.

## Set limits before connecting Telegram

- Use a separate bot token, a scoped model-provider credential and an explicit Telegram user allowlist. Keep the gateway token private.
- Mount only the data OpenClaw needs. Keep the Docker socket, host keys, backups and other application secrets outside the container.
- Keep skills and tool permissions limited to the initial workflow. Review a skill before installing it and confirm that a sandbox is active for the sessions that can call tools.
- Restrict access to internal networks independently of the container boundary. From the deployed container, verify that other LAN and tailnet services are unreachable and that the intended Telegram and model-provider traffic works.

## Connect and verify

Start the gateway and test a benign message from the allowed account. Confirm a second account cannot use the bot. Check logs for unexpected tool calls or credential values before enabling additional capabilities.

If you need the gateway UI, publish its origin on loopback and use `sudo tailscale serve --bg --https=3030 http://127.0.0.1:3030`. Keep gateway authentication and configure its allowed origin for the Serve URL. Verify access from an owner device. Leave the listener off if you only use Telegram.

For a suspected credential exposure, stop the gateway, revoke the bot and model-provider credentials and review the session and tool logs before restarting.
