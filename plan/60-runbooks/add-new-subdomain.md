# Runbook: Add a New Subdomain

**Last updated:** 2026-04-18

## Decision tree

```
Does this need to be reachable from the internet?
├── No  → Tailscale-only. Stop here. Use MagicDNS hostname.
└── Yes
    │
    Does it need auth?
    ├── No  → Public (Tunnel only, no Access)
    └── Yes
        │
        Is it called by machines (API/registry) or humans (browser)?
        ├── Machines → Bearer token OR CF Access service token
        └── Humans → CF Access with email OTP or Google SSO
```

## Type 1: Tailscale-only (internal dashboards)

Zero configuration beyond the service itself. Tailscale MagicDNS automatically gives you `<service>.<hostname>.<tailnet>.ts.net`.

Example: Beszel on `raccoonnest-main:8090` → `metrics.raccoonnest-main.<tailnet>.ts.net` works automatically.

Just add a DNS entry in Homepage dashboard for convenience.

**Update:** `plan/30-services/ports.md` (register port), `plan/30-services/<service>.md` (document).

## Type 2: Public, no auth (e.g., personal site)

Rare — only for truly public things (your site, public status page, public calendar).

### Steps

1. **Cloudflare Tunnel** — add public hostname
   - Cloudflare → Zero Trust → Networks → Tunnels → `raccoonnest-main` → Public Hostname → Add
   - Subdomain: `example` (for `example.<primary-domain>`)
   - Domain: `<primary-domain>`
   - Type: HTTP
   - URL: `http://localhost:<port>` if on raccoonnest-main, or `http://raccoonnest-ai-1:<port>` if tunneling through
2. **Verify DNS** — Cloudflare auto-creates CNAME; confirm in DNS panel
3. **Test** — `curl -I https://example.<primary-domain>` returns 200 (or your service's response)
4. **Update port registry + service doc**

## Type 3: Public, CF Access (admin UIs)

### Steps

1. **Cloudflare Tunnel** — add public hostname (same as above)
2. **Cloudflare Access** — create application
   - Zero Trust → Access → Applications → Add → Self-hosted
   - Name: `<service name>`
   - Domain: `example.<primary-domain>`
   - Session duration: 24h
3. **Create policy** (on the application):
   - Action: Allow
   - Include: Emails = `<your-inbox>`
4. **Test** — incognito browser → visit URL → should redirect to Cloudflare OTP login
5. **Update docs**

## Type 4: Public, bearer token / API

For services that get called by machines (Ollama API, registry, webhooks from client systems).

### Steps

1. **Cloudflare Tunnel** — add hostname as Type 2
2. **Cloudflare Access** with **service token**:
   - Zero Trust → Access → Service Auth → Service Tokens → Create
   - Name: `<service>-api-token`, duration: 1 year
   - Save Client ID + Secret to Vaultwarden
3. **Access policy** on the application:
   - Include: Service Token = the token you just created
4. **(Optional) App-level auth on top** — e.g., Ollama doesn't support auth natively, so relying on CF Access service token alone is acceptable. For Forgejo's registry, use Forgejo's own access tokens.
5. **Test** — curl with headers:
   ```bash
   curl -H "CF-Access-Client-Id: <id>" \
        -H "CF-Access-Client-Secret: <secret>" \
        https://example.<primary-domain>/api
   ```
6. **Update docs** — note how callers authenticate

## Type 5: Direct TCP (non-HTTP services like Minecraft)

Cloudflare Tunnel free tier doesn't proxy arbitrary TCP. You need direct port forwarding via your static IP.

### Steps

1. **DNS A record** — Cloudflare DNS → Add record:
   - Name: `example` (e.g., `mc` for `mc.<primary-domain>`)
   - IPv4: your your ISP static IP
   - **Proxy status: DNS only** (gray cloud — required for non-HTTP)
2. **Router port forward** — forward external TCP port → internal box IP:port
3. **UFW on target box:**
   ```bash
   sudo ufw allow <port>/tcp
   ```
4. **Test from outside your network:**
   ```bash
   nc -zv example.<primary-domain> <port>
   ```
5. **Security note** — this subdomain is NOT protected by Cloudflare. Service's own auth (Minecraft whitelist, etc.) is your only gate.
6. **Update docs**

## Verification checklist

- [ ] Subdomain registered in `plan/00-architecture.md` subdomain master table
- [ ] Port registered in `plan/30-services/ports.md`
- [ ] `plan/30-services/<service>.md` documents the access model
- [ ] If Access: policy created with correct include rules
- [ ] If service token: credentials in Vaultwarden
- [ ] DNS resolves correctly
- [ ] End-to-end test successful from phone on cellular (not same LAN)
- [ ] Uptime Kuma monitor added

## Related

- [`cloudflare-setup.md`](./cloudflare-setup.md)
- [`add-new-service.md`](./add-new-service.md)
- [`../35-guest-access/README.md`](../35-guest-access/README.md) — patterns for sharing access
