# Runbook: Migrate from Google Photos to Immich

**Last updated:** 2026-04-18
**Tool:** [immich-go](https://github.com/simulot/immich-go) — preserves timestamps, GPS, albums
**Time:** 1-8 hours depending on library size (mostly waiting for Google)

## Why this matters

Standard Immich import (e.g., `immich upload`) doesn't handle Google's metadata format. Google Photos stores EXIF-stripped JPEGs with metadata in sidecar `.json` files. Without proper handling:
- Original dates lost (everything appears as "uploaded today")
- GPS coordinates lost
- Albums not preserved
- Edited versions and originals conflated

`immich-go` is purpose-built for this. It reads Google Takeout exports and imports to Immich with metadata intact.

## Phase 1 — Take out data from Google (waiting-game step)

1. Go to [takeout.google.com](https://takeout.google.com)
2. Deselect everything at the top
3. Scroll, find **Google Photos**, select it
4. **Multiple formats / options:**
   - Leave format at default (original format, JSON sidecars)
   - Click "All photo albums included" if you want everything, OR select specific albums
5. Click "Next step"
6. Delivery: **Send download link via email**
7. Format: **.zip**, max file size: **50 GB** (larger = fewer archives; smaller = fewer failures but more archives)
8. Frequency: **Export once**
9. Create export

**Wait.** Google emails the download link. Can take:
- A few hours for small libraries (<20 GB)
- 1-3 days for large libraries (100+ GB)
- Occasionally Google fails and you have to restart

## Phase 2 — Download + organize archives

When Google's email arrives:

1. Download all archives (there may be multiple `.zip` files)
2. Save to an external drive or local staging area. Temporary location.
3. Verify SHA256 if Google provided hashes

**Do not extract yet.** `immich-go` reads the zips directly.

## Phase 3 — Prepare Immich

Make sure Immich is already running and you're logged in via Coolify deployment per P1 plan. Create a RaccoonNest API key:

- Immich UI → Settings → API Keys → New API Key
- Name: `google-photos-migration`
- Copy the key, save to Vaultwarden as `immich-api-key-migration`

Note the Immich URL (e.g., `https://photos.raccoonnest-main.<tailnet>.ts.net/api`).

## Phase 4 — Install immich-go

On your laptop (not the server — `immich-go` needs to read the zips, which might be on a local external drive):

```bash
# On Mac:
brew install simulot/tools/immich-go

# OR download binary:
# github.com/simulot/immich-go/releases → download latest for your OS
```

Verify:
```bash
immich-go --version
```

## Phase 5 — Dry run first

Always dry-run to preview. Does not upload anything.

```bash
immich-go upload from-google-photos \
    --server https://photos.raccoonnest-main.<tailnet>.ts.net \
    --api-key <paste key from Vaultwarden> \
    --dry-run \
    /path/to/takeout-*.zip
```

Output shows:
- How many files it found
- How many will be uploaded vs duplicates
- How many will be placed in each album
- Any problems (missing metadata, file format issues)

Read it carefully. If something looks wrong, fix the command before real run.

## Phase 6 — Real run

```bash
immich-go upload from-google-photos \
    --server https://photos.raccoonnest-main.<tailnet>.ts.net \
    --api-key <key> \
    /path/to/takeout-*.zip
```

**This will take a long time.** Upload speed = your upload bandwidth divided by photo count.
- 20 GB library: ~1h on 100 Mbps upload
- 100 GB library: ~4-6h
- 500 GB library: 1-2 days

You can safely Ctrl-C and restart; `immich-go` detects already-uploaded photos by hash and skips.

**Tip:** do this on `raccoonnest-main` directly if you've rsync'd zips there — LAN upload is always faster than over WAN.

## Phase 7 — Verify

In Immich UI:

1. **Count check:** Immich's stats panel should show ~same count as Google Photos had
2. **Date check:** pick 5-10 photos from different years; click each, verify date matches original
3. **GPS check:** photos with GPS show on map view
4. **Album check:** albums from Google Photos appear as albums in Immich
5. **Spot-check live photos + videos:** Immich handles both

If counts are significantly off, re-run `immich-go` — it's idempotent.

## Phase 8 — Start using Immich app

Once library is migrated:
1. Install Immich app on phone
2. Point at your server URL
3. Log in
4. Enable **Auto-backup** — Immich handles NEW photos going forward from this point
5. For a few months, keep Google Photos enabled too — belt-and-braces
6. After 3-6 months of clean auto-backup, you can turn off Google Photos auto-upload on your phone

## Phase 9 — Delete Google Photos (optional, wait longer)

Only after you're confident Immich is reliable:
1. Back up Immich data via restic (already in the backup script under `immich` tag — verify snapshot exists)
2. Test restore of a random photo from B2
3. If all good: Google Photos → Settings → Free up storage / delete

**Don't skip step 2.** Deleting your photos from Google before verifying restore from B2 is the one mistake you can't fix.

## Phase 10 — Clean up local staging

After verification:
- Delete Takeout zips from your external drive
- Note the deletion date
- Immich now the sole source

## Troubleshooting

**"Timeouts during upload":** Immich server might be rate-limiting. Add `--upload-parallel 2` (default is more aggressive). Slower but more reliable.

**"Duplicate detected, skipped":** Expected. `immich-go` uses content hash; if you're re-running, most files are already uploaded.

**"Missing date":** Some photos in Takeout lack JSON sidecars. `immich-go` will warn. These get current date; can be manually corrected in Immich after.

**"Album not created":** Albums with special characters sometimes fail. Create them manually in Immich, then re-run `immich-go` — it'll associate photos.

**"Partner sharing" photos (where you're shared on Google but not the owner):** Takeout doesn't include these fully. Ask the partner to re-share or skip.

## Alternative: live photos, Apple iCloud

Same playbook, different tool:
- **iCloud:** export via iCloud.com → download all
  - OR use the Apple Photos app → Select all → File → Export Original (preserves metadata)
  - OR use [icloudpd](https://github.com/icloud-photos-downloader/icloud_photos_downloader) for command-line automation
- Then `immich-go upload from-folder` for the extracted originals

## Verification

- [ ] Dry run succeeded with no errors
- [ ] Real upload completed
- [ ] Immich photo count within 5% of Google Photos count
- [ ] Random spot-check of dates, GPS, albums all preserved
- [ ] Mobile app installed, configured, auto-backup on
- [ ] Immich data in restic under `immich` tag
- [ ] Restore test of one photo successful
- [ ] CHANGELOG entry

## Related

- [`backups-setup.md`](./backups-setup.md) — Immich data retention
- [`data-migration.md`](./data-migration.md) — master migration doc
- Tool: [immich-go GitHub](https://github.com/simulot/immich-go)
- Immich docs on importing: [immich.app/docs/features/command-line-interface](https://immich.app/docs/features/command-line-interface)
