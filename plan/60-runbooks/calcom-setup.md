# Runbook: Cal.com Setup

**Last updated:** 2026-04-18
**Time:** 60 min
**Prerequisites:** Coolify, Cloudflare Tunnel, Resend API key, Google Cloud project (for OAuth)

## Step 1: Deploy via Coolify

Coolify → New → One-click templates → **Cal.com**.
- Project: `web-presence`
- Destination: `raccoonnest-main`
- Domain: `calendar-booking.<primary-domain>` (Tunnel hostname already added)
- Port: 3000 in container → **3020** on host
- Persistent volumes as template defaults (Postgres auto-provisioned by Coolify)

## Step 2: Required environment variables

Set in Coolify env panel:

```
NEXT_PUBLIC_WEBAPP_URL=https://calendar-booking.<primary-domain>
NEXTAUTH_URL=https://calendar-booking.<primary-domain>
NEXTAUTH_SECRET=<openssl rand -base64 32>
CALENDSO_ENCRYPTION_KEY=<openssl rand -base64 24>

# SMTP via Resend
EMAIL_FROM=cal@<primary-domain>
EMAIL_SERVER_HOST=smtp.resend.com
EMAIL_SERVER_PORT=587
EMAIL_SERVER_USER=resend
EMAIL_SERVER_PASSWORD=<your Resend API key>

# Google Calendar (set after step 3)
GOOGLE_API_CREDENTIALS=<JSON from Google OAuth setup>
```

Save secrets to Vaultwarden.

## Step 3: Google OAuth for calendar sync

1. `console.cloud.google.com` → new project "CalCom-RaccoonNest"
2. APIs & Services → Library → enable **Google Calendar API**
3. OAuth consent screen → External → fill in name `Cal.com (RaccoonNest)`, support email `<your-inbox>`, scopes: `calendar`, `calendar.events`
4. Publishing: keep in "Testing" mode if only you use it (simpler). Add yourself as test user.
5. Credentials → Create OAuth Client ID → Web application:
   - Authorized redirect URIs: `https://calendar-booking.<primary-domain>/api/integrations/googlecalendar/callback`
6. Download JSON credentials
7. Paste as `GOOGLE_API_CREDENTIALS` env var (single line, the entire JSON)
8. Redeploy Cal.com in Coolify

## Step 4: First-run setup

1. Visit `https://calendar-booking.<primary-domain>`
2. Cal.com onboarding wizard:
   - Username: `tim` (your booking URL becomes `calendar-booking.<primary-domain>/tim`)
   - Full name: Tim Borovkov
   - Time zone: Europe/<your-timezone>
3. Connect Google Calendar → authorize
4. Set availability (weekly hours)
5. Create event types:
   - "15-min intro" — 15 min, video call
   - "30-min call" — 30 min, video call
   - "60-min deep dive" — 60 min, video call

## Step 5: Public booking page

Your booking URL: `https://calendar-booking.<primary-domain>/tim`

Add to:
- `<primary-domain>` site footer / contact page
- Email signature
- GitHub profile

## Step 6: Cal Atoms / embeds (optional)

Cal.com supports embeddable widgets. Can embed booking on your Next.js site later.

## Verification

- [ ] `https://calendar-booking.<primary-domain>` loads
- [ ] Account created, Google Calendar connected
- [ ] Test booking from another email → confirmation arrives via Resend
- [ ] Event appears in your Google Calendar
- [ ] `/mnt/data/calcom` is being backed up under `app-data` tag

## Maintenance

Review release notes and take a backup before redeploying Cal.com with a new image.

Keep the booking origin on `127.0.0.1:3020` and test the public booking flow through the tunnel.

## Related

- [`cloudflare-setup.md`](./cloudflare-setup.md)
