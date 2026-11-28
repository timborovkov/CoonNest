# Runbook: Paperless-ngx Setup

**Last updated:** 2026-04-18
**Time:** 45 min
**Prerequisites:** Coolify, Cloudflare Tunnel, Syncthing (optional for phone-to-consume flow)

## Purpose

OCR-searchable receipt bucket — drop in any PDF or image with a total on it and search it later. Backed up under the `financial` tag with multi-year retention (see backups-setup.md).

## Step 1: Deploy via Coolify

Coolify → New → One-click templates → **Paperless-ngx**.
- Project: `personal-cloud`
- Destination: `raccoonnest-main`
- Use the [Compose example](../../examples/compose-templates/paperless.yml) with its loopback binding.
- Port: 8000 in container → **4010** on host

Coolify provisions Postgres + Redis + the tika/gotenberg sidecars required.

## Step 2: Volumes

- `/mnt/data/paperless/data` → `/usr/src/paperless/data`
- `/mnt/data/paperless/media` → `/usr/src/paperless/media`
- `/mnt/data/paperless/export` → `/usr/src/paperless/export`
- `/mnt/data/paperless/consume` → `/usr/src/paperless/consume`

## Step 3: Environment variables

```
PAPERLESS_URL=https://raccoonnest-main.<tailnet>.ts.net:4010
PAPERLESS_SECRET_KEY=<openssl rand -hex 32>
PAPERLESS_TIME_ZONE=Europe/<your-timezone>
PAPERLESS_OCR_LANGUAGE=eng+est+fin
PAPERLESS_ADMIN_USER=tim
PAPERLESS_ADMIN_PASSWORD=<strong password, save to Vaultwarden>
PAPERLESS_ADMIN_MAIL=<your-inbox>

# SMTP via Resend for notifications
PAPERLESS_EMAIL_HOST=smtp.resend.com
PAPERLESS_EMAIL_PORT=587
PAPERLESS_EMAIL_HOST_USER=resend
PAPERLESS_EMAIL_HOST_PASSWORD=<Resend API key>
PAPERLESS_EMAIL_FROM=receipts@<primary-domain>
PAPERLESS_EMAIL_USE_TLS=true
```

Note `PAPERLESS_OCR_LANGUAGE` — adjust to whatever languages your documents are in. Install extra language packs via `PAPERLESS_OCR_LANGUAGES` if needed.

## Step 4: Tailnet HTTPS

Run `sudo tailscale serve --bg --https=4010 http://127.0.0.1:4010` on main. Use that HTTPS URL in the app's settings and check it from an allowed device.

## Step 5: First access

Visit `https://raccoonnest-main.<tailnet>.ts.net:4010`, log in with admin creds.

## Step 6: Set up tags and correspondents

Paperless organizes by **tags** (what), **correspondents** (who), **document types** (kind), and **storage paths** (where files land physically).

Create tags at minimum:
- `receipt`
- `contract`
- `oü-accounting`
- `personal`
- `invoice`
- `tax`
- `annual-report`
- `client-<name>` (one per client)

Create correspondents as you encounter them (your bank, utility company, Amazon, etc. — Paperless can auto-suggest matches via rules after a few examples).

Create document types: `Receipt`, `Invoice`, `Contract`, `Statement`, `Report`.

## Step 7: Consume folder via Syncthing (phone scans)

You want: scan receipt on phone → shows up in Paperless automatically.

1. On phone: install any scan app (Adobe Scan, Microsoft Lens, built-in Notes on iOS) — save scans to a specific folder, e.g., `~/Documents/paperless-inbox` on the phone
2. Install Syncthing on phone
3. Create Syncthing folder on phone pointing at that scan-inbox folder
4. Share it with `raccoonnest-main`
5. On `raccoonnest-main`, accept the shared folder, path: `/mnt/data/paperless/consume`
6. Folder type on phone: **Send Only**; on `raccoonnest-main`: **Receive Only**
7. Now phone scans → sync → drop into Paperless consume folder → OCR'd and ingested within ~1 minute

## Step 8: Email consumption (optional)

Paperless can check an IMAP mailbox and auto-ingest attachments. Useful for: Amazon order receipts, Revolut statements, etc.

- Paperless → Mail → Add mail account (IMAP creds for a Gmail/mailbox you control)
- Add a rule: "Incoming from amazon.com → ingest PDF attachments, apply tag `receipt`, apply correspondent `Amazon`"

Only do this if you have a separate mailbox for auto-archive (don't let it ingest your whole personal inbox).

## Step 9: Initial backlog import

If you have a pile of old receipts/PDFs on your laptop or Drive:

```bash
# Copy them (individually or in batches) into /mnt/data/paperless/consume
# Paperless picks them up automatically, OCRs, adds them to inbox
```

Review in the Paperless UI Inbox, tag, assign correspondent, move out of Inbox.

## Step 10: Verify

- [ ] Login works
- [ ] Upload a test PDF manually via UI — OCR completes within ~30s
- [ ] Full-text search finds a word from the document
- [ ] Drop a PDF into consume folder → ingests
- [ ] Syncthing phone flow works
- [ ] `/mnt/data/paperless` in restic `financial` tag

## Maintenance

- Back up the database and data before updating the image.
- Weekly: review Inbox, categorize untagged docs
- Quarterly: export bundle for cold backup (Paperless → Export → Download bundle → store on backpack USB)
- Yearly: archive prior year's documents with `annual-archive-YYYY` tag

## Related

- [`cloudflare-setup.md`](./cloudflare-setup.md)
- [`backups-setup.md`](./backups-setup.md) — financial tag retention
