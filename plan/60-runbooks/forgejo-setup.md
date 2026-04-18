# Runbook: Forgejo (Self-Hosted Git + Container Registry)

**Last updated:** 2026-04-18
**Time:** 60 min
**Prerequisites:** Coolify, Cloudflare Tunnel, router port-forwarding ability

## Purpose

- Private Git repo hosting accessible from anywhere (client VPSes, Azure, etc.)
- Private container registry alongside
- Mirror of GitHub repos for redundancy

## Step 1: Deploy via Coolify

Coolify → New → One-click templates → **Forgejo** (or Gitea template, same codebase fork).
- Project: `dev-infrastructure`
- Destination: `raccoonnest-main`
- Domain: `git.<primary-domain>`
- Ports:
  - HTTP: container 3000 → host **7000**
  - SSH: container 22 → host **2222**

Coolify provisions Postgres.

## Step 2: Volumes

- `/mnt/data/forgejo/data` → `/data`
- `/mnt/data/forgejo/config` → `/etc/gitea`

## Step 3: Environment

```
APP_NAME=RaccoonNest Forgejo
RUN_MODE=prod
DOMAIN=git.<primary-domain>
SSH_DOMAIN=git.<primary-domain>
SSH_PORT=2222
SSH_LISTEN_PORT=22
ROOT_URL=https://git.<primary-domain>/
DISABLE_REGISTRATION=true
REQUIRE_SIGNIN_VIEW=false
INSTALL_LOCK=true

MAILER_ENABLED=true
MAILER_PROTOCOL=smtps
MAILER_SMTP_ADDR=smtp.resend.com
MAILER_SMTP_PORT=465
MAILER_USER=resend
MAILER_PASSWD=<Resend API key>
MAILER_FROM=forgejo@<primary-domain>

# Container registry (built into Forgejo)
PACKAGE_ENABLED=true
```

## Step 4: Cloudflare Tunnel hostname

`git.<primary-domain>` → `http://localhost:7000` with CF Access for web UI.

**Note:** Access protects the *web UI and API* but you need git and registry traffic to work without browser-based auth. Two options:

**Option A — Access Service Token for git/registry, Access user auth for UI:**
- Add CF Access policy that accepts either: (a) user email `<your-inbox>`, OR (b) service token
- Git clients and `docker login` send the service token via headers:
  ```
  CF-Access-Client-Id: <id>
  CF-Access-Client-Secret: <secret>
  ```

**Option B — bypass Access for API/git paths:**
- In CF Access application config, exclude paths `/api/v1/*`, `/<user>/<repo>.git/*`, `/v2/*` (OCI registry)
- Web UI is still protected
- Git and registry auth via Forgejo tokens

Option B is simpler. Start with that.

## Step 5: SSH access (port 2222)

Forgejo SSH listens inside container on 22, mapped to host 2222.

Router: forward **TCP port 2222** from public IP → `raccoonnest-main:2222`. Keep the existing SSH on port 22 for your direct access.

UFW on `raccoonnest-main`:
```bash
sudo ufw allow 2222/tcp
```

Test SSH:
```bash
ssh -T -p 2222 git@git.<primary-domain>
# Expected: "Hi there, <user>! You've successfully authenticated..." (after adding your SSH key)
```

## Step 6: First user + admin

1. Visit `https://git.<primary-domain>`
2. Forgejo prompts for installer → fill in DB (should auto-detect Coolify's Postgres), admin user `tim`, email `<your-inbox>`, strong password → save to Vaultwarden
3. Click install
4. Log in

## Step 7: Add SSH key

User settings → SSH/GPG Keys → Add Key → paste your laptop's `~/.ssh/id_ed25519.pub`.

Test:
```bash
ssh -T -p 2222 git@git.<primary-domain>
```

## Step 8: Create a test repo and push

```bash
# In Forgejo UI: New Repository → name: test-repo → Private
# On laptop:
git clone git@git.<primary-domain>:2222:tim/test-repo.git
cd test-repo
echo "# Test" > README.md
git add README.md
git commit -m "init"
git push origin main
```

Should work. If the ssh URL confuses you because of the port: Forgejo shows the correct clone URL on the repo page.

## Step 9: Container registry

Create an access token in Forgejo:
- User settings → Applications → Generate New Token
- Name: `docker-registry-push`
- Scopes: `write:package`, `read:package`
- Copy token → save to Vaultwarden

Login from laptop:
```bash
docker login git.<primary-domain> -u tim -p <token>
```

Push a test image:
```bash
docker pull hello-world
docker tag hello-world git.<primary-domain>/tim/hello-world:latest
docker push git.<primary-domain>/tim/hello-world:latest
```

In Forgejo UI → your user profile → Packages tab → see the image.

## Step 10: Access patterns for clients / remote deploys

### Clone on a client VPS (read-only)

1. Forgejo → repo → Settings → Deploy Keys → Add new deploy key
2. Paste the VPS's SSH pubkey, label it "acme-vps-readonly"
3. On VPS: `git clone git@git.<primary-domain>:2222:tim/acme-project.git` works (read only)

### Pull container image in Azure/AWS

1. Forgejo user → Applications → Generate token scoped `read:package` only
2. On the deploy target:
   ```bash
   docker login git.<primary-domain> -u tim -p <readonly-token>
   docker pull git.<primary-domain>/tim/my-app:latest
   ```

Rotate tokens per-environment. Documented in [`plan/35-guest-access/README.md`](../35-guest-access/README.md).

## Step 11: Mirror GitHub repos

For redundancy: set up Forgejo to auto-mirror GitHub repos you care about.

- Forgejo → New Migration → **GitHub** → paste repo URL → select **Mirror** → Interval: 24h
- Forgejo pulls from GitHub daily, you can clone/push from either

Do this for:
- `github.com/timborovkov/raccoon-nest` (this repo)
- Your personal site repo
- Any important client repos

## Verification

- [ ] `https://git.<primary-domain>` loads behind CF Access (web UI)
- [ ] `git clone git@git.<primary-domain>:2222:tim/test-repo.git` works from laptop
- [ ] `docker push git.<primary-domain>/tim/hello-world:latest` works
- [ ] `docker pull git.<primary-domain>/tim/hello-world:latest` works from another machine with token
- [ ] `/mnt/data/forgejo` in restic `app-data` tag
- [ ] Forgejo Postgres in nightly pg_dump

## Maintenance

- Watchtower auto-updates
- Monthly: clean stale tokens (user → Applications → review)
- Yearly: rotate all deploy keys

## Related

- [`plan/35-guest-access/README.md`](../35-guest-access/README.md)
- [`build-strategy.md`](./build-strategy.md)
