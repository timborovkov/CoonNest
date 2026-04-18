# Guest Access Patterns

**Last updated:** 2026-04-18

How to grant trusted others access to specific things on RaccoonNest, and how to revoke cleanly.

**Default posture: no guest access.** Grant only what's specifically needed, scope to specific resources, time-limit where possible.

## Principles

1. **Named users over shared credentials.** Each guest gets their own account where possible. Easier to audit, easier to revoke.
2. **Least privilege.** Read-only first. Upgrade only if needed.
3. **Time limits.** Use expiring tokens and sessions.
4. **Document everything.** Who has access to what, when granted, when to review.
5. **Revocation is half the work.** Every grant runbook includes a revocation section.

## The access registry

Maintain `plan/50-credentials.md` with a "Guest Access" section:

```markdown
## Guest Access

| Guest | Service | Granted | Expires | Purpose |
|---|---|---|---|---|
| Alice (alice@...) | Shared Immich album "Wedding 2026" | 2026-03-15 | 2026-06-15 | Family photos |
| Bob (bob@acme.com) | Forgejo repo acme-project (read-only deploy key) | 2026-04-01 | indefinite | CI/CD pulls |
| Carol (...) | SSH user on raccoonnest-main | 2026-02-10 | 2026-05-10 | Helping debug |
```

Review this table monthly. Remove stale entries.

## By access type

Each has its own file in this directory:

- [`ssh-access.md`](./ssh-access.md)
- [`coolify-access.md`](./coolify-access.md)
- [`inference-api-access.md`](./inference-api-access.md)
- [`open-webui-access.md`](./open-webui-access.md)
- [`jupyter-access.md`](./jupyter-access.md)
- [`forgejo-access.md`](./forgejo-access.md)
- [`immich-album-access.md`](./immich-album-access.md)
- [`syncthing-access.md`](./syncthing-access.md)
- [`monitoring-access.md`](./monitoring-access.md)

## Global revocation procedure

If a relationship ends badly, or keys leak:

1. Identify all access granted to that person (check registry)
2. For each resource: follow its revocation procedure
3. Update registry — move entry to "Revoked" section with date + reason
4. Verify they can't still get in (test from their angle: try accessing with revoked creds)
5. If SSH/shell was involved: rotate any secrets they might have seen while inside
6. Postmortem if needed

---

## SSH access

**Pattern:** create a dedicated Linux user, add their SSH key, do NOT grant sudo.

### Grant

```bash
# On raccoonnest-main (as you):
sudo adduser --disabled-password guest-alice
sudo -u guest-alice mkdir -p /home/guest-alice/.ssh
sudo -u guest-alice chmod 700 /home/guest-alice/.ssh
echo "ssh-ed25519 AAAA... alice@..." | sudo tee /home/guest-alice/.ssh/authorized_keys
sudo chmod 600 /home/guest-alice/.ssh/authorized_keys
sudo chown -R guest-alice:guest-alice /home/guest-alice/.ssh
```

Optionally restrict further:
```bash
sudo vim /etc/ssh/sshd_config.d/guests.conf
```

```
Match User guest-alice
    ForceCommand /bin/bash
    PermitTTY yes
    AllowTcpForwarding no
    X11Forwarding no
    PermitTunnel no
```

```bash
sudo systemctl reload sshd
```

Tell Alice the username, hostname (`raccoonnest-main`), and that she'll need Tailscale to reach it.

### Revoke

```bash
sudo deluser --remove-home guest-alice
```

If they had Tailscale share access, revoke that too: Tailscale admin → devices → remove their device from your tailnet.

---

## Coolify dashboard

Coolify supports multiple users with basic roles (admin, viewer).

### Grant

1. Coolify → Teams → Add member → email
2. Role: **Viewer** (read-only) unless they actively need to deploy
3. They get invite email, create account, can log in at `coolify.<primary-domain>` (still behind CF Access — so **add them to CF Access policy too**):
   - Cloudflare Zero Trust → Access → Applications → Coolify → Policy → add their email
4. Document grant in registry

### Revoke

1. Coolify → Teams → remove member
2. Remove from CF Access policy

---

## Inference API (Ollama)

**Pattern:** dedicated bearer token, scoped by rate limit if possible.

### Grant

1. Generate a unique bearer token: `openssl rand -hex 24`
2. Add to your OpenClaw / Open WebUI / reverse proxy auth config as a valid token
3. Share via **Bitwarden Send** (expiring link, password-protected):
   - Vaultwarden → Send → New Text Send
   - Text: the bearer token
   - Max access count: 1
   - Expires in 7 days
   - Share the URL to Alice

They use:
```bash
curl https://ollama-api.<primary-domain>/v1/chat/completions \
     -H "Authorization: Bearer <their-token>" \
     -H "CF-Access-Client-Id: <shared-or-their-service-token-id>" \
     -H "CF-Access-Client-Secret: <secret>" \
     -d '{"model":"qwen2.5:14b", "messages":[...]}'
```

**Note:** CF Access service token is also required. Either share a dedicated one per guest, or a shared one rotated quarterly.

### Revoke

Remove bearer token from auth config. Rotate CF Access service token.

---

## Open WebUI (chat UI)

### Grant

1. Open WebUI → Admin Panel → Users → Add
2. Email, role "user" (not "admin"), password
3. Add email to CF Access policy for `ollama-chat.<primary-domain>`
4. Send creds via Bitwarden Send

### Revoke

1. Open WebUI → remove user
2. Remove from CF Access

---

## Jupyter (for code/training sessions)

Jupyter's default auth is a shared token — you can't give each user a different token easily.

Options:
- **Spin up a dedicated Jupyter instance per guest** (short-term only, feels heavy)
- **Share the main Jupyter token with CF Access guard** — guest needs both (your CF Access policy with their email added, AND the Jupyter token you share via Bitwarden Send)

Accept that Jupyter access means they can run arbitrary code on your AI box. Only grant to people you'd trust not to abuse GPU / break stuff.

### Revoke

Remove from CF Access + rotate Jupyter token (restart Jupyter container with new token).

---

## Forgejo (Git + container registry)

### Public repo access

Just set repo visibility to Public in Forgejo. Anyone can clone without auth.

### Private repo — collaborator (full clone+push)

1. Forgejo → repo → Settings → Collaborators → Add user
2. Guest creates Forgejo account at `git.<primary-domain>` (you've added them to CF Access policy first)
3. They set up SSH key in their Forgejo profile
4. They clone: `git clone git@git.<primary-domain>:2222:tim/repo.git`

### Private repo — deploy key (read-only, clone-only, no login)

1. Forgejo → repo → Settings → Deploy Keys → Add new
2. Paste the consumer's SSH pubkey
3. They use that key to clone (no Forgejo account needed)
4. Useful for CI/CD on client VPSs

### Container registry — pull-only token

1. Forgejo → user → Applications → Generate Token scoped `read:package` only
2. Share via Bitwarden Send
3. They use: `docker login git.<primary-domain> -u tim -p <token>`

### Revoke

- Collaborator: Remove from repo collaborators
- Deploy key: Delete deploy key
- Container token: Revoke token in Forgejo

---

## Immich albums

### Grant

1. Immich → create album → add photos → Share
2. Options:
   - **By email**: Immich sends invite, they create account, see only the shared album (you can give them access to multiple albums later)
   - **Public link**: password-protected, expiring, no account needed
3. Public link is easier for family members who don't want another account

### Revoke

1. Immich → album → Share → Remove user / revoke link
2. If they're in your Immich as a user: remove them entirely (Admin panel)

---

## Syncthing

Syncthing doesn't really have "guest access" — it's peer-to-peer with trust.

### Alternative: share files via Paperless-ngx or Cryptomator vault URL

- **Paperless-ngx:** add guest user with access to specific tags/correspondents only
- **Cryptomator vault:** share encrypted vault + unlock key via Bitwarden Send (they need Cryptomator app)

Or: send via any normal file transfer (S3 presigned URL, Send, etc.) rather than trying to make Syncthing work for guests.

### Revoke

- Paperless-ngx user: delete
- Cryptomator: rotate vault passphrase (all current holders lose access; share new passphrase with those you trust)

---

## Monitoring / Status pages

### Public status page for clients

Per [`client-monitoring-setup.md`](../60-runbooks/client-monitoring-setup.md):
- Uptime Kuma → Status Pages → create per-client page
- Filter monitors by client tag
- Public URL → share

No "access" to revoke — the URL is just public. Remove from Uptime Kuma if ending engagement.

### Giving a client a Kuma API token for scripting

Rare; not recommended (they get visibility into your infra). If needed:
- Uptime Kuma → Settings → API Keys → create
- Scope to read-only
- Share via Bitwarden Send

---

## Patterns NOT supported (by policy)

- Shared master passwords
- Permanent SSH keys without rotation schedule
- Direct access to `/mnt/data/*` for any guest
- Guest access to Vaultwarden as a user (exception: emergency access per [`succession.md`](../60-runbooks/succession.md))
- Guest access to Rotki, Paperless (financial), Forgejo admin, Coolify admin

## Quarterly review

Calendar reminder: "Review guest access" every 3 months.
- Open registry in `plan/50-credentials.md`
- Each row: still needed? Revoke if not.
- Test that revoked entries actually can't get in

## Related

- [`../60-runbooks/doc-discipline.md`](../60-runbooks/doc-discipline.md) — credential registry upkeep
- [`../60-runbooks/succession.md`](../60-runbooks/succession.md) — emergency access
- [`../60-runbooks/cloudflare-setup.md`](../60-runbooks/cloudflare-setup.md) — CF Access policies
