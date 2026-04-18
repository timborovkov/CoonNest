# Runbook: Client / Third-Party Monitoring

**Last updated:** 2026-04-18
**Prerequisites:** Uptime Kuma operational per [`monitoring-setup.md`](./monitoring-setup.md)

## Purpose

Uptime Kuma monitors not just RaccoonNest but anything HTTP-reachable: client production sites, client APIs, your other personal projects. Group them, give clients their own public status page.

## Structure

### Status Groups in Uptime Kuma

In the UI → Tags or Groups:
- `RaccoonNest` — your own infra (already set up)
- `Client: Acme Corp` — one per client
- `Client: Beta Inc`
- `Personal` — your other projects not on RaccoonNest
- `Third-party` — services you depend on (Cloudflare, B2, Tailscale control plane)

Assign every monitor to a group.

## Adding a new client

Say you're starting work with Acme Corp.

### 1. Create monitors

For each endpoint you want to watch:
- Type: HTTP(s)
- URL: `https://acme.com`, `https://api.acme.com/health`, etc.
- Name: `Acme — main site`, `Acme — API health`, `Acme — admin dashboard`
- Interval: 5 min (1 min is aggressive; 5 is plenty for personal monitoring)
- Retries: 2 (to avoid alerting on momentary blips)
- Tags: `Client: Acme Corp`

Specific checks to consider:
- **Home page HTTP 200**
- **/health or /ping endpoint** (if they have one — keyword match on expected response)
- **Cert expiry** — Uptime Kuma automatically warns when <30 days
- **DNS resolution** — separate monitor type "DNS"
- **TCP port open** — for non-HTTP services

### 2. Per-client status page

Uptime Kuma → Status Pages → **Add Status Page**:
- Name: `Acme Corp Status`
- Slug: `acme-corp`
- Theme: light
- **Monitors to show:** select only the Acme Corp tag
- Public: yes
- URL: `https://uptime.raccoonnest-main.<tailnet>/status/acme-corp`

For a more professional URL: CNAME `status-acme.<primary-domain>` → the uptime hostname, though this isn't trivial over Tailscale. Simpler: share the public URL directly.

Alternatively: use Cloudflare Pages or a dedicated status-page tool (like `ntfy.sh/status`) that's public. Uptime Kuma's status pages work behind tunnel + public hostname if you add one.

**For public client status pages:**
- Create new Cloudflare Tunnel hostname `status-acme.<primary-domain>` → `http://localhost:8091/status/acme-corp`
- **No CF Access** on this one — public
- Share URL with client

### 3. Alerts per client

Per monitor or per tag, set notification channels:
- Default: ntfy to your phone
- Optional: Slack webhook for the client's incident channel (Uptime Kuma → Notifications → Slack → add client's webhook URL)
- Optional: Email via Resend for critical (cert expiry, all-sites-down)

If the client wants their own notifications (they get pinged when their site goes down):
- Don't use your ntfy (reveals your topic)
- Use a per-client email or a dedicated Slack channel

### 4. Monthly check-in

Each month:
- Review flapping monitors (down/up cycles — usually indicates a threshold issue, not a real outage)
- Adjust intervals if too noisy
- Archive monitors for ended engagements

## Removing a client

When an engagement ends:
- Disable monitors (don't delete — retain history in case you need to reference)
- Mark status page private or delete
- Revoke any CF Access tokens they had
- Archive notes in your client tracking

## Personal project monitoring

Same pattern for your own non-RaccoonNest projects:
- Tag: `Personal`
- Monitors for each project's live URL, staging URL, API endpoints
- Status page `https://status.<primary-domain>` (public) showing your projects

## Verification

- [ ] Per-client tag created in Uptime Kuma
- [ ] Monitors configured
- [ ] Status page URL works
- [ ] Notification routes correctly (your channels, not client's)
- [ ] Documented in `plan/30-services/monitoring-clients.md` which clients and what monitored

## Related

- [`monitoring-setup.md`](./monitoring-setup.md)
- [`plan/35-guest-access/README.md`](../35-guest-access/README.md)
