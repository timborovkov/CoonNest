# Runbook: Documentation Discipline

**Last updated:** 2026-04-18

## The purpose of these docs

These docs exist because you're sometimes away from RaccoonNest for months. Future-you in a hotel at 2 AM needs to debug something without context. These docs are that context.

Docs are worthless if out of date. Maintenance is the hard part.

## Rules

### 1. Update docs the same day you change things.

Changed a port, rotated a secret, added a service? Doc it immediately, same session. Not "I'll write it up tomorrow." Tomorrow-you won't.

### 2. No secrets in the repo. Ever.

The repo is public. Anything that ends up there is public. See `.gitignore` for what to keep out.

### 3. Commit per change, push to GitHub same day.

Small atomic commits are easier to undo, audit, understand. `git log --oneline` should read like a narrative of the project.

Commit message format: short and specific.
- ✅ `paperless: add non-English OCR languages`
- ✅ `coolify: bump build resource cap to 3 cores (was 2)`
- ❌ `updates`
- ❌ `stuff`

### 4. Date-stamp every file

Top of every doc file:
```markdown
# Runbook: Whatever

**Last updated:** 2026-04-18
```

When you edit the doc, update the date. Helps future-you know how stale.

### 5. Write for "I have no memory of this."

Every runbook should be usable by you-in-6-months with zero recent context. If you find yourself writing "obviously X," stop and write out what X is.

Good test: could someone technical but unfamiliar with RaccoonNest follow this runbook to success?

### 6. Screenshots for anything visual

Coolify UIs, Cloudflare dashboards, complicated config screens — take a screenshot, commit it into `plan/assets/`, reference in the doc. Links rot when UIs change; screenshots explain intent regardless.

Store in `plan/assets/screenshots/<service>-<YYYY-MM>/<name>.png`. Don't bloat the repo with huge PNGs — optimize with `oxipng` or `pngcrush`.

### 7. CHANGELOG per change

`CHANGELOG.md` at repo root. Entries dated. One date = many bullet points is fine.

```markdown
# Changelog

## 2026-04-18
- Added Vaultwarden deployment runbook
- Paperless-ngx: enabled additional OCR language
- Rotated ntfy topic (reason: accidental leak in chat screenshot)

## 2026-04-15
- Initial raccoonnest-main install complete
- Base hardening done
- Tailscale joined
```

Read top-down to see recent activity. Oldest-at-bottom or top-down? **Newest at top** — what you want when scanning.

### 8. ADRs for big decisions

`plan/70-decisions/NNN-short-title.md`:
```markdown
# ADR 008: Firefly III removed from plan

**Date:** 2026-04-18
**Status:** Accepted

## Context
Original plan included Firefly III for personal finance tracking...

## Decision
Remove from plan. Custom Next.js accounting tool to be built later.

## Consequences
- Simpler deployment
- Receipts still managed via Paperless-ngx
- Finance tracking deferred
```

Numbered, monotonically increasing. Once "Accepted," don't edit — write a new ADR that supersedes.

### 9. Postmortems for incidents

`plan/80-postmortems/YYYY-MM-DD-what-happened.md`. Every incident, no matter how small. Format:

```markdown
# Postmortem: Coolify update broke cloudflared

**Date:** 2026-04-XX
**Severity:** High (30 min public site outage)

## Timeline
- 03:02 — Coolify auto-update ran
- 03:05 — All public subdomains started 502ing
- 03:11 — ntfy alert fired
- 03:15 — Investigated: cloudflared systemd service stopped
- 03:18 — Restarted cloudflared: `sudo systemctl start cloudflared`
- 03:20 — All subdomains green

## Root cause
Coolify update restarted Docker daemon, which doesn't trigger cloudflared restart on the host.

## Action items
- [ ] Add cloudflared health check to Uptime Kuma
- [ ] Document the "restart cloudflared if Coolify updates" step in upgrade-coolify.md
- [ ] Consider moving cloudflared into a Docker container managed by Coolify

## Lessons
Hidden couplings between host services and Coolify-managed services.
```

Every postmortem produces at least one action item. Close them.

### 10. Syncthing the repo to your laptop for offline access

On laptop, Syncthing share `~/runbook/` two-ways with `raccoonnest-main:/home/tim/runbook/`. When you're on a plane without internet, `~/runbook` is your entire operational knowledge base.

### 11. Print the current architecture doc

Paper copy of `plan/00-architecture.md` stays in your apartment. PDF render:
```bash
pandoc plan/00-architecture.md -o architecture.pdf
```

Reprint when the doc changes meaningfully. Once a quarter is plenty.

## Per-service docs

Every service in Coolify gets a file at `plan/30-services/<service>.md`:
```markdown
# <service>

**Deployed:** 2026-XX-XX
**Box:** raccoonnest-main
**Port:** 4010
**Subdomain:** receipts.<primary-domain>
**Access:** Tailscale grant and application login

## What it does
[one paragraph]

## Data location
[path in /mnt/data]

## Backup tag
[which restic tag]

## Secrets
[listed by name only; values in Vaultwarden]

## How to restart
[command]

## Known issues
[anything]

## Related runbooks
[links]
```

This is the card-catalog for "what do I have running?"

## Enforcement

The rule is: you can't deploy a new service until its `plan/30-services/<service>.md` exists. Add this to the [`add-new-service.md`](./add-new-service.md) runbook checklist.

## Related

- [`add-new-service.md`](./add-new-service.md)
- [`add-new-subdomain.md`](./add-new-subdomain.md)
