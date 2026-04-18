# Runbook: Cloudflare Setup (DNS + Email + Tunnel + Access)

**Last updated:** 2026-04-18
**Applies to:** Initial Cloudflare configuration for `<primary-domain>` and `<secondary-domain>`
**Estimated time:** 2 hours including DNS propagation wait
**Prerequisites:** Both domains registered at Namecheap, `raccoonnest-main` operational and on Tailscale

## Overview

This runbook does four things, in order:

1. Moves DNS for `<primary-domain>` and `<secondary-domain>` from Namecheap to Cloudflare
2. Sets up email forwarding from both domains to `<your-inbox>`
3. Sets up redirects: `<secondary-domain>` + `www.*` → `<primary-domain>`
4. Deploys Cloudflare Tunnel + Zero Trust Access for your public subdomains

Do each section in full before moving to the next. DNS propagation takes time — plan a ~90 minute block.

---

## Part 1: Move DNS to Cloudflare

Do this for **both** `<primary-domain>` and `<secondary-domain>` independently. They are separate zones in Cloudflare.

### 1.1 Create Cloudflare account

If you don't have one: sign up at `cloudflare.com`. Use your `<your-inbox>` email. Enable 2FA immediately (TOTP via Aegis/Raivo, or YubiKey if you already have one).

### 1.2 Add first site: `<primary-domain>`

1. Cloudflare dashboard → **Add a Site** → enter `<primary-domain>` → **Free plan** → Continue.
2. Cloudflare scans existing Namecheap DNS records. **Review everything on the next page:**
   - Keep: any records you actually use (existing A record for the old site, any MX records, TXT for verification)
   - **Delete anything you don't recognize** — it's likely stale
   - If your current site is hosted somewhere specific (Vercel, Netlify, GitHub Pages, etc.), the A/CNAME records for it will be imported. We'll replace these later when Next.js deploys, but leave them for now so the site doesn't go dark during transition.
3. Continue to the "Change your nameservers" step. Cloudflare shows two nameservers like:
   ```
   ada.ns.cloudflare.com
   kurt.ns.cloudflare.com
   ```
   (Yours will be different; copy exactly.)

### 1.3 Change nameservers at Namecheap

1. Log into Namecheap.
2. Domain List → `<primary-domain>` → **Manage**.
3. **Nameservers** section → dropdown → **Custom DNS**.
4. Enter the two Cloudflare nameservers. Click the green checkmark to save.
5. You might see a warning about Namecheap services breaking — accept; we're moving off Namecheap DNS.

### 1.4 Wait for DNS propagation

Propagation takes 1-24 hours, usually 1-3. Cloudflare emails when active.

While waiting, verify:
```bash
dig <primary-domain> NS
```

Once it returns Cloudflare nameservers, proceed. Until then, your old DNS still works.

### 1.5 Repeat for `<secondary-domain>`

Same steps as 1.2-1.4 with `<secondary-domain>`.

### 1.6 Baseline Cloudflare settings (both zones)

For each zone:

- **SSL/TLS → Overview → Encryption mode: Full (strict)**
- **SSL/TLS → Edge Certificates → Always Use HTTPS: On**
- **SSL/TLS → Edge Certificates → Automatic HTTPS Rewrites: On**
- **SSL/TLS → Edge Certificates → Minimum TLS Version: 1.2**
- **Security → Bots → Bot Fight Mode: On** (free tier)
- **Security → Settings → Security Level: Medium**
- **Speed → Optimization → Brotli: On**
- **Caching → Configuration → Browser Cache TTL: Respect existing headers**

---

## Part 2: Email Routing

Cloudflare Email Routing forwards incoming email to `<your-inbox>`. Zero cost, works for any address at your domain via catch-all.

### 2.1 Enable Email Routing on `<primary-domain>`

1. Cloudflare → `<primary-domain>` zone → **Email** → **Email Routing** → **Get Started**.
2. Cloudflare will propose adding MX records + SPF TXT. **Accept** — Cloudflare tells you if any existing MX records will be removed. If you have any old MX records (from Namecheap or elsewhere), they conflict with Email Routing — let Cloudflare remove them.
3. After MX records are added, you're taken to the Email Routing management page.

### 2.2 Add destination address

1. **Destination addresses** tab → **Add destination address** → enter `<your-inbox>`.
2. Cloudflare sends a verification email to `<your-inbox>`. Click the link.
3. Address now shows "Verified".

### 2.3 Create catch-all rule

1. **Routing rules** tab.
2. Look for **Catch-all address** (not "Custom addresses"). Edit → enable.
3. Action: **Send to an email**.
4. Destination: `<your-inbox>`.
5. Save.

**Result:** any email to any address `@<primary-domain>` forwards to `<your-inbox>`.

### 2.4 Repeat for `<secondary-domain>`

Same steps on the `<secondary-domain>` zone.

### 2.5 Test

From any other email account, send test messages:
- `hi@<primary-domain>`
- `random-test-xyz@<primary-domain>`
- `tim@<secondary-domain>`
- `me@<secondary-domain>`
- `whatever@<secondary-domain>`

All should arrive at `<your-inbox>` within seconds.

### 2.6 Change destination later

One place: Cloudflare Email Routing → Destination addresses → Add new → verify → Routing rules → Catch-all → change destination → Save. Takes effect immediately.

Document the current destination in `plan/50-credentials.md` so you always know where email is going.

---

## Part 3: Redirects

### 3.1 `www.<primary-domain>` → `<primary-domain>`

On `<primary-domain>` zone:

1. **Rules → Redirect Rules → Create rule**
2. Rule name: `www.<primary-domain> to <primary-domain>`
3. **When incoming requests match:**
   - Field: `Hostname`
   - Operator: `equals`
   - Value: `www.<primary-domain>`
4. **Then:**
   - Type: `Static`
   - URL: `https://<primary-domain>${uri}` — preserves the path after the domain
   - Status code: `301` (permanent)
   - Preserve query string: On
5. Deploy.

**Also add a DNS A record** for `www.<primary-domain>`:
- Type: A
- Name: `www`
- IPv4: any IP (this gets rewritten by the redirect rule anyway — `1.2.3.4` is fine as a placeholder)
- Proxy status: **Proxied** (orange cloud) — required so Cloudflare can intercept and apply the redirect

### 3.2 `<secondary-domain>` → `<primary-domain>`

On `<secondary-domain>` zone:

1. **Rules → Redirect Rules → Create rule**
2. Rule name: `<secondary-domain> to <primary-domain>`
3. **When incoming requests match:**
   - Field: `Hostname`
   - Operator: `in`
   - Values: `<secondary-domain>`, `www.<secondary-domain>`
4. **Then:**
   - Type: `Static`
   - URL: `https://<primary-domain>${uri}`
   - Status code: `301`
   - Preserve query string: On
5. Deploy.

**DNS records** on `<secondary-domain>`:
- A record `<secondary-domain>` → `1.2.3.4` (placeholder) — **Proxied**
- A record `www.<secondary-domain>` → `1.2.3.4` (placeholder) — **Proxied**

Both need to exist for Cloudflare to intercept them.

### 3.3 Test

```bash
curl -I https://www.<primary-domain>
# Should return: HTTP/2 301, Location: https://<primary-domain>/

curl -I https://<secondary-domain>/whatever
# Should return: HTTP/2 301, Location: https://<primary-domain>/whatever

curl -I https://www.<secondary-domain>
# Should return: HTTP/2 301, Location: https://<primary-domain>/
```

---

## Part 4: Cloudflare Tunnel + Zero Trust Access

### 4.1 Enable Zero Trust

1. Cloudflare dashboard → **Zero Trust** (left nav). Confirm to create a Zero Trust organization.
2. Team name: pick something (e.g., `raccoonnest`). This becomes part of auth URLs.
3. Plan: **Free** (up to 50 users — plenty).

### 4.2 Identity provider

1. Zero Trust → **Settings → Authentication → Login methods**.
2. Add **One-Time PIN** method (email-based OTP). Required — emails `<your-inbox>` a 6-digit code for login. Works without additional provider setup.
3. Optionally add **Google OAuth** too for one-click login on supported devices. Cloudflare's docs cover OAuth app setup in Google Cloud Console.

### 4.3 Create the tunnel

1. Zero Trust → **Networks → Tunnels → Create a tunnel**.
2. Connector type: **Cloudflared**.
3. Tunnel name: `raccoonnest-main`.
4. Save.
5. Next screen shows install command. Copy the Linux 64-bit command (looks like `sudo cloudflared service install eyJ...`).

### 4.4 Install `cloudflared` on `raccoonnest-main`

SSH into `raccoonnest-main`:
```bash
# Install cloudflared
curl -L https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64.deb -o /tmp/cloudflared.deb
sudo dpkg -i /tmp/cloudflared.deb

# Run the install command Cloudflare gave you (includes the tunnel credentials token)
sudo cloudflared service install eyJhXXX....  # your actual command from the dashboard

# Verify
sudo systemctl status cloudflared
```

Back in Cloudflare dashboard, the tunnel should now show as **connected**.

### 4.5 Add public hostnames

For each public subdomain, add to the tunnel config:

1. Zero Trust → Networks → Tunnels → `raccoonnest-main` → **Public Hostname** tab.
2. **Add a public hostname:**
   - Subdomain: `<primary-domain>` (for root) or `coolify.<primary-domain>`, etc.
   - Domain: `<primary-domain>` (dropdown)
   - Type: `HTTP`
   - URL: `localhost:3010` (the port your service listens on)
3. Save.

Cloudflare auto-creates a CNAME DNS record pointing to the tunnel. You don't need to manage DNS for these manually.

**Add all P1 public subdomains now** (placeholders until services deploy — tunnel can add them even before the service is running; they'll 502 until the service comes up):

| Subdomain | Type | URL |
|---|---|---|
| `<primary-domain>` | HTTP | `localhost:3010` (Next.js site) |
| `raccoonnest-main.<primary-domain>` | HTTP | `localhost:3050` (status page) |
| `calendar-booking.<primary-domain>` | HTTP | `localhost:3020` (Cal.com) |
| `coolify.<primary-domain>` | HTTP | `localhost:8000` |
| `vault.<primary-domain>` | HTTP | `localhost:8100` |
| `receipts.<primary-domain>` | HTTP | `localhost:4010` (Paperless) |
| `git.<primary-domain>` | HTTP | `localhost:7000` (Forgejo) |

For P2 (Ollama etc., running on `raccoonnest-ai-1`), the tunnel needs to reach those ports. Since `cloudflared` runs on `raccoonnest-main` and `raccoonnest-ai-1` is on Tailscale, use tailnet hostname in the URL:
- `ollama-chat.<primary-domain>` → `http://raccoonnest-ai-1:3001`
- `ollama-api.<primary-domain>` → `http://raccoonnest-ai-1:11434`
- etc.

You can add these now (they'll 502 until AI-1 is up) or wait until P2.

### 4.6 Cloudflare Access policies

For each **auth-protected subdomain**:

1. Zero Trust → **Access → Applications → Add an application → Self-hosted**.
2. **Application name:** e.g., "Coolify"
3. **Session duration:** 24 hours
4. **Application domain:** subdomain like `coolify.<primary-domain>`
5. Next page: **Add a policy**:
   - Policy name: "Tim only"
   - Action: `Allow`
   - Include → **Emails** → `<your-inbox>`
6. Save.

Do this for each of:
- `coolify.<primary-domain>`
- `vault.<primary-domain>`
- `receipts.<primary-domain>`
- `git.<primary-domain>`
- (Later) `ollama-chat.<primary-domain>`, `comfyui.<primary-domain>`, `jupyter.<primary-domain>`, `agent.<primary-domain>`, `mc-admin.<primary-domain>`

**For the Ollama API** (`ollama-api.<primary-domain>`): don't use user-auth Access. Use a **service token** instead:

1. Zero Trust → Access → Service Auth → Service Tokens → Create a service token.
2. Name: `ollama-api-token`
3. Duration: 1 year (rotate yearly).
4. You get a Client ID and Client Secret. Record in Vaultwarden.
5. Policy on the `ollama-api.<primary-domain>` Application: Allow → Include → Service Token → select the token you just created.

API callers (OpenCode, scripts) include headers:
```
CF-Access-Client-Id: <client_id>
CF-Access-Client-Secret: <client_secret>
Authorization: Bearer <your-ollama-bearer-token>
```

### 4.7 Test each protected subdomain

- Open an incognito browser window
- Visit `https://coolify.<primary-domain>`
- Should get redirected to Cloudflare Access login → enter `<your-inbox>` → check inbox for OTP → enter it
- After login, Cloudflare proxies to Coolify
- If Coolify isn't up yet, you'll see a 502 — expected

---

## Part 5: SPF / DKIM / DMARC for sending email

Email Routing handles **inbound**. For **outbound** (Cal.com confirmation emails, Coolify notifications, Uptime Kuma alerts) we use Resend.

### 5.1 Sign up for Resend

1. Sign up at `resend.com` with `<your-inbox>`.
2. **Domains → Add Domain → `<primary-domain>`**.
3. Resend shows DNS records to add.

### 5.2 Add Resend's DNS records on `<primary-domain>`

In Cloudflare, add:

- **SPF (TXT):** Cloudflare Email Routing already has an SPF record. Resend needs to be added to it. Find the existing TXT record for `<primary-domain>` that starts with `v=spf1` and **add** `include:amazonses.com` (or whatever Resend provides). Final looks like:
  ```
  v=spf1 include:_spf.mx.cloudflare.net include:amazonses.com ~all
  ```
- **DKIM (TXT):** Resend shows a CNAME record like `resend._domainkey` → `<resend-value>`. Add as CNAME.
- **MX for bounces:** Resend may request MX for `bounce.<primary-domain>` — add.

Back in Resend, click "Verify" on each record. Within 5-10 minutes all should go green.

### 5.3 DMARC

Add a TXT record for `_dmarc.<primary-domain>`:
```
v=DMARC1; p=quarantine; rua=mailto:<your-inbox>; pct=100; adkim=s; aspf=s
```

- `p=quarantine` — suspicious-looking spoofs go to spam (not rejected outright; you can tighten to `p=reject` later)
- `rua=mailto:<your-inbox>` — weekly aggregate reports about who's sending email claiming to be from your domain (good for catching abuse)

### 5.4 Get Resend API key

Resend → API Keys → Create → scope "Sending access", domain `<primary-domain>`. Copy immediately (shown once), paste in Vaultwarden.

Use this API key in:
- Coolify (Settings → Notifications → Email)
- Cal.com (.env EMAIL_SERVER_HOST=smtp.resend.com, port 587, user `resend`, password=API key)
- Uptime Kuma (Notifications → Email → SMTP with same Resend creds)
- Vaultwarden (.env SMTP_HOST, etc.)

### 5.5 Test

Send a test email via Resend dashboard to `<your-inbox>`. Should arrive in seconds, not in spam.

---

## Part 6: Lockdown

### 6.1 Rotate Cloudflare API token

In Cloudflare → My Profile → API Tokens → Create Token:
- Template: "Edit zone DNS" (or Custom with minimal scope)
- Zone: `<primary-domain>` and `<secondary-domain>`
- Permissions: `Zone:DNS:Edit` only
- TTL: 1 year

Save token to Vaultwarden. This is what scripts/tools use when they need to modify DNS (rarely).

**Do NOT use Global API Key** for anything. Create scoped tokens.

### 6.2 2FA on Cloudflare

Cloudflare → My Profile → Authentication → 2FA: add TOTP (Aegis/Raivo). Optionally add YubiKey as a second factor.

Generate recovery codes, print them, put in sealed envelope at home.

### 6.3 Document

Add to `plan/40-network.md`:
- Both domains' nameservers (Cloudflare)
- Redirect rules
- Email Routing destination (`<your-inbox>`) — with note "changeable in Cloudflare → Email Routing"
- Resend sending domain

Add to `plan/50-credentials.md`:
- Cloudflare account: email, 2FA method (no actual secret)
- Resend: email, API key location (in Vaultwarden)

Commit and push.

---

## Verification checklist

- [ ] `dig <primary-domain> NS` shows Cloudflare nameservers
- [ ] `dig <secondary-domain> NS` shows Cloudflare nameservers
- [ ] Test email to `anything@<primary-domain>` arrives at `<your-inbox>`
- [ ] Test email to `anything@<secondary-domain>` arrives at `<your-inbox>`
- [ ] `curl -I https://www.<primary-domain>` returns 301 to `<primary-domain>`
- [ ] `curl -I https://<secondary-domain>` returns 301 to `<primary-domain>`
- [ ] `curl -I https://www.<secondary-domain>` returns 301 to `<primary-domain>`
- [ ] Tunnel shows connected in Cloudflare Networks → Tunnels
- [ ] `https://coolify.<primary-domain>` prompts for Cloudflare Access login; after OTP it reaches Coolify (or 502 if Coolify not yet configured)
- [ ] Resend sending domain verified (all green)
- [ ] Test email from Resend dashboard reaches `<your-inbox>`
- [ ] DMARC record set to `p=quarantine`
- [ ] Cloudflare 2FA enabled
- [ ] Recovery codes printed and sealed

## Troubleshooting

**Email Routing not forwarding:** Check destination is verified. Check MX records are Cloudflare's (`*.mx.cloudflare.net`). Previous MX records from Namecheap conflict — must be removed.

**Redirect not working:** Ensure the DNS A record for the source hostname is **proxied** (orange cloud). Redirect rules only apply to proxied traffic.

**Tunnel 502:** The backend service isn't listening on the port specified. SSH to the box, check `sudo ss -tlnp | grep <port>`.

**Cloudflare Access OTP email not arriving:** Check spam. Verify Cloudflare Access is using your correct identity email. Check your rate limit — too many tries blocks temporarily.

**`curl` returns Cloudflare error page instead of your service:** Service isn't running, or tunnel isn't routing correctly. Check `sudo journalctl -u cloudflared` for errors.

## Next runbooks

- [`vaultwarden-setup.md`](./vaultwarden-setup.md)
- [`coolify-setup.md`](./coolify-setup.md)
- [`deploy-personal-site.md`](./deploy-personal-site.md)
