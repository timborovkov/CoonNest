# Runbook: Minecraft Server (Toggleable)

**Last updated:** 2026-04-18
**Time:** 1-2 hours initial setup
**Prerequisites:** Coolify, your ISP static IP, router port forwarding access

## Goal

Lightly-modded Minecraft server that's **off by default**, toggled on for play sessions (~20h/year), world safely backed up.

## Step 1: Crafty Controller (management UI)

Deploy first — Crafty manages Minecraft instances.

Coolify → Docker Compose:
```yaml
services:
  crafty:
    image: registry.gitlab.com/crafty-controller/crafty-4:latest
    container_name: crafty
    restart: unless-stopped
    ports:
      - "8123:8443"   # Crafty web UI
      - "25565:25565" # Minecraft port (mapped to host)
      - "25500-25600:25500-25600"  # reserved for extra servers
    volumes:
      - /mnt/data/crafty/backups:/crafty/backups
      - /mnt/data/crafty/logs:/crafty/logs
      - /mnt/data/crafty/servers:/crafty/servers
      - /mnt/data/crafty/config:/crafty/app/config
      - /mnt/data/crafty/import:/crafty/import
    environment:
      - TZ=Europe/<your-timezone>
```

Cloudflare Tunnel: `mc-admin.<primary-domain>` → `http://localhost:8123` with CF Access.

First access: Crafty shows initial admin password in container logs:
```bash
docker logs crafty | grep -i password
```
Log in, change password, save to Vaultwarden.

## Step 2: Create a Minecraft server

In Crafty UI:
1. Servers → Create New → Minecraft Java
2. Server name: `raccoonnest-mc`
3. Type: **Forge** (for mods) or **Paper** (vanilla-ish, plugins)
4. Minecraft version: latest stable (or the version your friends play)
5. RAM: 4-8 GB (scale based on modpack)
6. Port: 25565 (default)
7. Create

Crafty downloads the server jar + sets up world.

## Step 3: Add mods (if Forge)

1. Find mods on CurseForge or Modrinth
2. Download `.jar` files
3. In Crafty → Server → Files → `mods/` → Upload
4. Make sure all friends use the same mod list
5. Restart server in Crafty

For a managed modpack: download the server pack `.zip` from CurseForge/Modrinth, use Crafty's "Import" feature.

## Step 4: Router port forwarding

On your home router:
- Forward **TCP port 25565** from external to `raccoonnest-main:25565`
- If Crafty is on `raccoonnest-main`, this is straightforward

On `raccoonnest-main`:
```bash
sudo ufw allow 25565/tcp
```

## Step 5: DNS

Cloudflare DNS on `<primary-domain>`:
- A record `mc.<primary-domain>` → your your ISP static IP
- **Proxy status: DNS only** (gray cloud) — Cloudflare proxying doesn't work for arbitrary TCP

Test:
```bash
dig mc.<primary-domain> A
# Should return your static IP

# From outside your network:
nc -zv mc.<primary-domain> 25565
```

Friends connect to `mc.<primary-domain>` in Minecraft client.

## Step 6: Default OFF

In Crafty → Server → Settings → **Autostart on Crafty startup: OFF**.

Also in Coolify: Crafty container's "auto-start on boot" should be ON (so the UI is always accessible), but within Crafty, the MC server itself stays stopped.

## Step 7: Turn on to play

Option A — Crafty web UI:
1. Visit `mc-admin.<primary-domain>` → log in
2. Server → Start
3. Wait ~30 seconds for "Server online"
4. You + friends join via `mc.<primary-domain>` in MC client

Option B — API (for automation / OpenClaw skill):
```bash
# Crafty has an API. Generate a token in Crafty UI → Users → API keys.
curl -X POST "https://mc-admin.<primary-domain>/api/v2/servers/<server-uuid>/action/start_server" \
    -H "Authorization: Bearer <token>" \
    -H "CF-Access-Client-Id: <id>" \
    -H "CF-Access-Client-Secret: <secret>"
```

## Step 8: Turn off after play

Crafty UI → Server → Stop. Wait for "Server offline". Container stops, RAM freed.

## Step 9: Backups

### Crafty's built-in backups

Crafty → Server → Backups → Schedule:
- Daily backup at 04:00
- Retention: 7 copies
- Destination: `/mnt/data/crafty/backups` (on persistent volume)

### restic coverage

The restic backup script includes `/mnt/data/minecraft` (or wherever Crafty stores worlds):
- Check world location in Crafty: Server → Files
- Ensure path is covered in [`backups-setup.md`](./backups-setup.md) — update if needed

## Step 10: Optional — move server between boxes

If you want headroom for a big modpack:
1. In Crafty: Stop server → Backup → Download
2. On `raccoonnest-ai-1`: deploy Crafty there (as a separate instance)
3. Import the backup
4. Update router port forward: 25565 → `raccoonnest-ai-1:25565`
5. Update DNS if using box-specific subdomains

Or: just keep both boxes potentially running Crafty, point router to whichever has the currently-active server.

## Verification

- [ ] `mc-admin.<primary-domain>` loads Crafty behind CF Access
- [ ] Can start server from Crafty UI, connect from Minecraft client
- [ ] `mc.<primary-domain>` resolves to static IP
- [ ] Server stops cleanly, RAM freed
- [ ] Backup schedule configured
- [ ] World backed up in restic under `minecraft` tag

## Maintenance

- Minor MC version bumps: Crafty can auto-download jars
- Major version bumps (breaking mods): test on a dev server first
- Mod updates: update all mods together, test with a friend before a real session

## Related

- [`cloudflare-setup.md`](./cloudflare-setup.md)
- [`backups-setup.md`](./backups-setup.md)
