# Runbook: Add a Server to Coolify

**Last updated:** 2026-04-18
**Time:** 15 min
**Prerequisites:** Coolify on `raccoonnest-main`, target box fully set up with Docker + Tailscale

Applies to: adding `raccoonnest-ai-1` (P2), future `raccoonnest-ai-2`, or `raccoonnest-agent` (optional third box).

## Procedure

### Step 1: Prepare the target box

On the target (e.g., `raccoonnest-ai-1`):
- Docker installed
- SSH access working from `raccoonnest-main` (key-based, no password)
- Tailscale joined and running

### Step 2: Add in Coolify UI

1. Coolify → Servers → **Add Server**
2. Name: `raccoonnest-ai-1`
3. IP: use Tailscale hostname (`raccoonnest-ai-1`) — no need for LAN IP
4. Port: 22
5. User: `tim` (the user with sudo + docker group membership)
6. Private Key: Coolify shows options:
   - **Use existing:** if you've already set up a Coolify-managed key, paste it
   - **Generate new:** Coolify generates a keypair, shows you the public key

Let Coolify generate a new key — keeps Coolify's identity separate from your personal SSH.

### Step 3: Add the public key to target

Copy the public key from Coolify's UI. On target:
```bash
echo "ssh-ed25519 AAAA... coolify@raccoonnest-main" >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
```

### Step 4: Test connection

Back in Coolify: click **Validate** (or "Check connection"). Coolify SSHes in and runs diagnostic commands.

If green → proceed. If red → check error message. Common issues:
- Wrong user
- Key not in `authorized_keys`
- Tailscale not running on target
- Firewall on target blocking SSH

### Step 5: Install Coolify agent

Coolify auto-installs its agent on the target when you first deploy something there. Alternatively, click **Install Coolify Agent** manually.

The agent is just a small daemon that reports status back to the Coolify controller.

### Step 6: Deploy a test service

In Coolify, create a new app:
- Source: Docker image `nginx:latest`
- **Destination: `raccoonnest-ai-1`** (new dropdown option)
- Port mapping: 8999:80
- Deploy

On `raccoonnest-ai-1`:
```bash
docker ps | grep nginx
# Should show the container running
```

From Coolify: `curl http://raccoonnest-ai-1:8999` returns the nginx welcome page.

### Step 7: Clean up test

Delete the nginx app from Coolify.

## Using the new server

When deploying any future app/service:
- Coolify UI → create app → **"Destination Server"** dropdown → pick server
- Same compose/Dockerfile, just placed on a different host

### Recommended placement (for reference, already in architecture doc)

| Service | Server |
|---|---|
| Coolify itself, Vaultwarden, Immich, Syncthing, Forgejo, Cal.com, Paperless, OpenClaw, monitoring, CF Tunnel, Next.js site, status page (main) | `raccoonnest-main` |
| Ollama, Open WebUI, ComfyUI, Whisper, Kokoro TTS, Jupyter, status page (ai-1) | `raccoonnest-ai-1` |
| Minecraft (P3) | `raccoonnest-main` default, move to `raccoonnest-ai-1` for modded servers if you want headroom |

## Removing a server

If a box is being decommissioned:

1. Coolify → Servers → select server → redeploy all apps to a different server OR delete apps first
2. Click Remove Server
3. On target (if still alive): uninstall Coolify agent: `docker rm -f coolify-sentinel`

## Troubleshooting

**"Connection refused":** SSH service on target isn't running, or firewall blocks port 22. Verify `sudo systemctl status ssh` and `sudo ufw status`.

**"Permission denied (publickey)":** public key not added to `authorized_keys`, or wrong user, or file permissions wrong.

**"Host key verification failed":** the target's SSH host key changed (e.g., OS reinstall). Coolify keeps a `known_hosts`; remove the target from it via the UI or `~/.ssh/known_hosts` on the Coolify container.

## Related

- [`full-setup-ai.md`](./full-setup-ai.md)
- [`coolify-setup.md`](./coolify-setup.md)
