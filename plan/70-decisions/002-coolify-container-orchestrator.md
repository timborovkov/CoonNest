# ADR 002: Coolify as the container orchestrator

**Date:** 2026-04-18
**Status:** Accepted

## Context

Need a PaaS layer over Docker for easier deployments, service templates, backups, and multi-server management. Top candidates were Coolify and Dokploy.

## Decision

**Coolify.**

Rationale:
- Apache 2.0 licensed, self-hostable forever
- ~50k GitHub stars, larger community and ecosystem than Dokploy (~15k)
- 280+ service templates (Immich, Vaultwarden, Paperless, Cal.com, Forgejo, etc. — everything RaccoonNest needs)
- Built-in S3 backups (connects directly to Backblaze B2 — dual backup layer alongside restic)
- Multi-server support — one Coolify controls deployments to both `raccoonnest-main` and `raccoonnest-ai-1` from one UI
- Active development, well-documented auto-update flow
- API for automation (future OpenClaw skill integration)

## Consequences

### Positive

- Single UI for all container management across both boxes
- Auto-update keeps Coolify patched without manual intervention
- Built-in Postgres management for services needing DBs
- Watchtower-style image auto-updates for services

### Negative

- Vendor lock-in risk (mitigated: everything is plain Docker underneath; migration path is `docker compose` if Coolify ever dies)
- Coolify itself needs resources (~2 GB RAM overhead)
- Build resource caps needed to prevent build storms from starving services

### Neutral

- Coolify's own backups go to B2 alongside restic — two independent backup layers

## Alternatives considered

- **Dokploy** — smaller community, fewer templates, would have worked
- **Portainer** — good but more IT-focused, less "PaaS"
- **Plain docker compose** — too manual for this many services
- **Kubernetes (k3s)** — massive overkill for 2-3 boxes
- **Dokku** — older, less active
