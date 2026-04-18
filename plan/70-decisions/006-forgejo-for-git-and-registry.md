# ADR 006: Forgejo for self-hosted Git + container registry

**Date:** 2026-04-18
**Status:** Accepted

## Context

Want:
- Private Git hosting accessible from anywhere (client VPSs, Azure, AWS)
- Private container registry for images I don't want on GHCR
- Same-origin service to reduce operational surface

## Decision

**Forgejo** (community fork of Gitea). Self-hosted on `raccoonnest-main`, accessible at `git.<your-domain>` via Cloudflare Tunnel.

- Git over HTTPS (CF Access for UI) and SSH on port 2222 (router forward)
- Container registry endpoint: `git.<your-domain>` (same domain)
- Access patterns: Forgejo user accounts, deploy keys for client VPS pulls, scoped tokens for Docker push/pull

## Consequences

### Positive

- One service covers two needs (Git + registry)
- Active community, MIT licensed, free forever
- Mirror GitHub repos into Forgejo for independent backup
- No GitHub dependency for private work
- Accessible via standard git/docker tooling — client VPSs and cloud deploys don't need anything special

### Negative

- Forgejo listening on SSH port 2222 requires router port forward (minor)
- Uses Coolify-managed Postgres — tied to Coolify health

### Neutral

- Backed up under `app-data` tag; repos and DB dumps included

## Alternatives considered

- **Gitea** — Forgejo's upstream; Forgejo has better recent release cadence and community
- **GitLab CE** — heavier (2+ GB RAM), more features than needed
- **Gogs** — less active than Forgejo
- **Harbor** (registry only) — would need Gitea anyway for repos; Forgejo includes the registry

## Related

- Runbook: `60-runbooks/forgejo-setup.md`
