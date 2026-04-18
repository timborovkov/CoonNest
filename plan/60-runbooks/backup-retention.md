# Runbook: Backup Retention Verification

**Last updated:** 2026-04-18

The backup retention policy is defined in [`backups-setup.md`](./backups-setup.md) and applied automatically every night by `backup.sh`. This runbook covers how to **verify it's actually working** and what to do when storage misbehaves.

## Quick health check (30 seconds)

Run anytime:

```bash
sudo /root/scripts/backup-status.sh
```

Output shows, per tag, current snapshot count vs policy. Anything outside policy is flagged. Sample:

```
=== Local repo /mnt/backup/restic ===
Tag           Snapshots   Policy max   Status
immich        17          17           OK
files         14          14           OK
dbs           21          21           OK
coolify       13          13           OK
ai            11          11           OK
vault         24          24           OK
financial     30          30           OK
minecraft     9           9            OK
app-data      14          14           OK

=== B2 repo b2:tim-raccoonnest-backup:/restic ===
(same format)

=== Repo size ===
Local:   312 GB
B2:      298 GB

=== Free space ===
/mnt/backup:  1.2 TB free of 2.0 TB (60% used)
```

Script sketch: [`../../examples/scripts/backup-status.sh`](../../examples/scripts/backup-status.sh)

## Manual verification (one-off)

If you want to inspect manually without the script:

```bash
source /root/.restic-env

# Snapshot count by tag, local repo:
restic -r /mnt/backup/restic snapshots --json \
  | jq -r '.[].tags[]' | sort | uniq -c | sort -rn

# Same for B2:
restic -r b2:tim-raccoonnest-backup:/restic snapshots --json \
  | jq -r '.[].tags[]' | sort | uniq -c | sort -rn

# Repo size, local:
restic -r /mnt/backup/restic stats --mode raw-data

# Repo size, B2:
restic -r b2:tim-raccoonnest-backup:/restic stats --mode raw-data

# Disk free on backup drive:
df -h /mnt/backup
```

## What "in policy" means

For a tag with policy `--keep-daily 7 --keep-weekly 4 --keep-monthly 6`:
- After at least 6 months of backups, you should see ~17 snapshots for that tag (some overlap reduces total slightly)
- During the first weeks/months: fewer, growing each night
- Exact target maxes per tag are in [`backups-setup.md` § Retention policy](./backups-setup.md#retention-policy-canonical)

If a tag is **above** policy: `forget --prune` isn't running successfully. See troubleshooting below.

If a tag is **below** policy and the system has been running >6 months: backups for that tag are failing. Check logs.

## Manual prune (if automatic isn't working)

The nightly `backup.sh` calls `forget --prune` after each backup. If something prevented it from running:

```bash
source /root/.restic-env

# Local repo, all tags at once with current policy:
restic -r /mnt/backup/restic forget --tag immich    --keep-daily 7  --keep-weekly 4 --keep-monthly 6  --prune
restic -r /mnt/backup/restic forget --tag files     --keep-daily 7  --keep-weekly 4 --keep-monthly 3  --prune
restic -r /mnt/backup/restic forget --tag dbs       --keep-daily 14 --keep-weekly 4 --keep-monthly 3  --prune
restic -r /mnt/backup/restic forget --tag coolify   --keep-daily 7  --keep-weekly 4 --keep-monthly 2  --prune
restic -r /mnt/backup/restic forget --tag ai        --keep-daily 7  --keep-weekly 2 --keep-monthly 2  --prune
restic -r /mnt/backup/restic forget --tag vault     --keep-daily 14 --keep-weekly 4 --keep-monthly 6  --prune
restic -r /mnt/backup/restic forget --tag financial --keep-daily 14 --keep-weekly 4 --keep-monthly 12 --prune
restic -r /mnt/backup/restic forget --tag minecraft --keep-daily 7  --keep-weekly 2                   --prune
restic -r /mnt/backup/restic forget --tag app-data  --keep-daily 7  --keep-weekly 4 --keep-monthly 3  --prune

# Same on B2:
# (replace the repo URL above)
```

Pruning a B2 repo is slow (object-by-object delete over the network). Expect 10-30 minutes for the first full prune if it's been skipped for a while.

## Troubleshooting: storage filling up

Symptoms: `/mnt/backup` >85%, or B2 usage approaching budget.

### 1. Are snapshots actually being pruned?

```bash
sudo /root/scripts/backup-status.sh
```

If snapshot counts are above policy max → prune isn't running. Check:
- Cron entry exists: `sudo crontab -l | grep backup.sh`
- Last successful run: `tail -100 /var/log/raccoonnest-backup.log`
- Look for errors around `forget --prune` lines

Common cause: a previous failed backup left a lock on the repo. Unlock:
```bash
restic -r /mnt/backup/restic unlock
restic -r b2:tim-raccoonnest-backup:/restic unlock
```

Then re-run `backup.sh` manually:
```bash
sudo /root/scripts/backup.sh
```

### 2. Are exclusions working for `immich`?

The `immich` tag should exclude cache, thumbs, and transcoded video — these regenerate from originals and don't need backing up.

Check what's actually being backed up under `immich`:
```bash
restic -r /mnt/backup/restic ls latest --tag immich | grep -E "cache|thumb|encoded-video"
```

Should return nothing. If it returns paths, the exclude flags in `backup.sh` aren't being honored. Fix:
- Re-check the `--exclude` flags in `backup.sh` step 3 + step 5 for the `immich` line
- After fixing, the next backup picks up the new exclusions; old snapshots still contain them and shrink only as they age out of retention

### 3. Is a single huge dataset distorting the picture?

```bash
restic -r /mnt/backup/restic stats --mode files-by-contents | head -30
```

Shows largest files. If something unexpected (e.g., a 200GB video accidentally synced into Syncthing) is dominating, decide: keep it or delete from source + wait for retention to age it out.

### 4. Did the photo library grow more than expected?

Check Immich library size:
```bash
sudo du -sh /mnt/data/immich/library
```

This is your floor for the `immich` tag — restic dedup means snapshots can't be smaller than the library itself. If the library is 400GB and your B2 budget is 200GB, the budget is wrong, not the policy.

Options:
- Increase B2 budget (it's ~$0.005/GB-month, so 400GB = $2/mo)
- Reduce `immich` retention further (drop monthly snapshots — `--keep-monthly 3` instead of 6)
- Move some photos to cold archive (delete from Immich, store elsewhere)

### 5. Free up space immediately (if disk is full RIGHT NOW)

Reduce a non-critical tag's retention temporarily:
```bash
# Aggressive — keep only last week of minecraft + ai:
restic -r /mnt/backup/restic forget --tag minecraft --keep-last 7 --prune
restic -r /mnt/backup/restic forget --tag ai        --keep-last 7 --prune
```

This buys time. Then investigate the root cause.

## Verifying after policy changes

If you intentionally change the retention numbers (in `backup.sh` AND `backups-setup.md` AND `00-architecture.md` — all three must stay in sync):

1. Update all three places, commit
2. Pull on raccoonnest-main: `cd ~/runbook && git pull`
3. Re-deploy script: `sudo cp ~/runbook/scripts/backup.sh /root/scripts/backup.sh`
4. Run manually once to apply new policy: `sudo /root/scripts/backup.sh`
5. Verify with `backup-status.sh` — counts should now match new policy

## Verifying retention after a Recovery USB rebuild of a box

After rehydrating `raccoonnest-main` from a Recovery USB, the **B2 repository is unchanged** — it still has all snapshots from before the loss. The local repo is reinitialized from scratch.

To check B2 retention is intact:
```bash
source /root/.restic-env
restic -r b2:tim-raccoonnest-backup:/restic snapshots | tail -50
```

Should show snapshots back to as far as your policy keeps. Local repo will only have whatever has been backed up since the rebuild.

## What about Coolify's own S3 backup?

Coolify writes its own backup to a different B2 prefix: `b2:tim-raccoonnest-backup:/coolify/`. Retention there is set in Coolify's UI — Settings → Backup → Retention. Default is 7 days, which is fine; we have separate restic coverage of `/mnt/data/coolify` for longer history.

To check Coolify's B2 prefix:
```bash
b2 ls --recursive tim-raccoonnest-backup coolify/
```

(Requires `b2` CLI: `pip install b2`. Optional — Coolify UI shows the same info.)

## Verification checklist

After the first quarterly maintenance (per [`ongoing-maintenance.md`](./ongoing-maintenance.md)):

- [ ] `backup-status.sh` runs cleanly, all tags within policy
- [ ] Snapshot counts have plateaued (not still growing weekly)
- [ ] Local repo size is stable month-over-month
- [ ] B2 repo size is stable month-over-month
- [ ] Free space on `/mnt/backup` is healthy (>30% free)
- [ ] B2 usage is within budget per [`maintenance.sh`](../../examples/scripts/maintenance.sh) §5

If all green: retention is working as designed.

## Related

- [`backups-setup.md`](./backups-setup.md) — initial backup configuration + policy table
- [`test-restore.md`](./test-restore.md) — verifying restores work (separate concern from retention)
- [`ongoing-maintenance.md`](./ongoing-maintenance.md) — quarterly cadence
- [`secret-rotation.md`](./secret-rotation.md) — rotating B2 keys, restic passphrase
- Script sketch: [`../../examples/scripts/backup.sh`](../../examples/scripts/backup.sh)
- Script sketch: [`../../examples/scripts/backup-status.sh`](../../examples/scripts/backup-status.sh)
