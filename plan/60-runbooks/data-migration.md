# Runbook: Data Migration

**Last updated:** 2026-04-18

When RaccoonNest comes up for the first time, things from your previous life need to move into it. This runbook indexes those migrations.

## Sources → targets

| What | From | To | Priority | Runbook |
|---|---|---|---|---|
| Photos & videos | Google Photos | Immich | **Highest** | [`google-photos-migration.md`](./google-photos-migration.md) |
| Photos & videos | iCloud Photos | Immich | High | [`google-photos-migration.md`](./google-photos-migration.md) §Alternative |
| Photos & videos | iPhone camera roll (ongoing) | Immich | (auto) | Mobile app auto-backup |
| Passwords | Chrome / Apple Keychain | Vaultwarden | Low (optional) | [`bitwarden-migration.md`](./bitwarden-migration.md) |
| Documents (receipts, contracts) | Manual (Drive, email, paper scans) | Paperless-ngx | Medium | [Below §Documents](#documents-receipts-contracts) |
| Git repos (private) | GitHub | Forgejo (mirror) | Medium | [Below §GitHub mirror](#github-repos--forgejo-mirror) |
| Notes | Obsidian/Apple Notes/whatever | Self-decide | Low | (no runbook — manual) |
| Financial CSVs | Revolut app | Syncthing folder | Low (ongoing) | [Below §Revolut](#revolut-statements--syncthing) |
| Calendar | Google Calendar | Cal.com (read-only sync) | High | Built into Cal.com setup |
| TOTP codes | Aegis/Raivo, paper | Same — don't migrate | — | Keep where they are |

Photos and Cal.com are the ones with the highest tax (most data, most metadata-sensitive). Everything else is opportunistic.

## Photos and videos

The big migration. See dedicated runbook: [`google-photos-migration.md`](./google-photos-migration.md).

Key points:
- Use [`immich-go`](https://github.com/simulot/immich-go), not generic Immich CLI — preserves timestamps, GPS, albums
- Plan a few-hour to multi-day window depending on library size
- Keep Google Photos enabled in parallel for 3-6 months (belt-and-braces)
- Don't delete from Google until restore-from-B2 verified

## Passwords (optional)

Honestly skippable. Vaultwarden can be your password manager **for new credentials only**. Old Chrome/Keychain entries stay where they are; over time they organically migrate as you visit each site and Vaultwarden offers to save.

If you want to do a bulk migration: [`bitwarden-migration.md`](./bitwarden-migration.md). But it's optional, and the runbook calls that out.

## Documents (receipts, contracts)

No bulk import needed. Paperless-ngx is for new documents going forward.

For old papers that you want digitized:
1. Scan with phone (any app works — Adobe Scan, native Notes app, Microsoft Lens)
2. Save to Syncthing-monitored folder on phone
3. Syncthing replicates to `raccoonnest-main:/mnt/data/paperless/consume/`
4. Paperless picks up, OCRs, ingests
5. You tag in Paperless UI

For digital documents already on your laptop:
- Copy to `/mnt/data/paperless/consume/` (via Syncthing or `scp`)
- Same flow

There's no rush — Paperless works incrementally, no big "migration day" needed.

## GitHub repos → Forgejo mirror

Private repos worth mirroring: anything client-related, anything you need offline access to during travel.

**One-time bulk mirror:**

For each private repo:
1. In Forgejo: click `+` → New Migration → GitHub
2. URL: `https://github.com/timborovkov/repo-name`
3. Auth: GitHub PAT with `repo:read` scope
4. Mirror: **YES** (this is the key — Forgejo will auto-pull updates)
5. Interval: 24h
6. Migrate

After: pushing to GitHub auto-syncs to Forgejo within 24h. Or manually trigger from Forgejo UI.

**Going forward:**
- New repos: pick where to host (GitHub for public, either for private)
- For dual-hosted: push to GitHub, let mirror handle Forgejo

## Revolut statements → Syncthing

For accounting records (multi-year retention) and the future custom finance tool.

Monthly cadence:
1. Open Revolut app → Statements → download as CSV
2. Save to a Syncthing-monitored folder, e.g., `~/Sync/financial/revolut/YYYY-MM.csv`
3. Syncs to `raccoonnest-main:/mnt/data/sync/financial/revolut/`
4. Lives there for future custom tool to ingest

Monthly calendar reminder: 5th of each month.

## Calendar

Cal.com Google Calendar OAuth integration handles this — it reads availability from your Google Calendar and writes new bookings back. You don't migrate anything; the sync IS the integration.

Configured during [`calcom-setup.md`](./calcom-setup.md) Step 3.

## What NOT to migrate

Some things are better left where they are:

- **TOTP codes (Aegis/Raivo):** stay on phone where they are. Encrypted backup to backpack USB is the right level. Don't move into Vaultwarden — that bundles 2FA into the same place as passwords (defeating the purpose).
- **Browser bookmarks:** keep in browser sync (Chrome sync, Apple). Migrating to a self-hosted Karakeep adds maintenance burden for marginal value.
- **iCloud Wi-Fi passwords:** keep Apple Keychain handling these — Vaultwarden doesn't sync Wi-Fi to iOS as cleanly.
- **iMessage / Signal / Telegram history:** doesn't migrate; live on phone.
- **Email archive:** Stays at your existing email provider. Cloudflare Email Routing handles forwarding going forward, not archive.

## CHANGELOG entries

Each migration gets a CHANGELOG entry when complete:

```
## 2026-XX-XX — Google Photos migration
- 38,402 photos migrated to Immich via immich-go
- Albums preserved
- Verified restore of 5 random photos from B2
- Google Photos retained as backup for 6 months minimum
```

## Related

- [`google-photos-migration.md`](./google-photos-migration.md)
- [`bitwarden-migration.md`](./bitwarden-migration.md)
- [`paperless-setup.md`](./paperless-setup.md)
- [`forgejo-setup.md`](./forgejo-setup.md)
