# ADR 005: Build off-platform (GHCR / Forgejo registry); Coolify pulls

**Date:** 2026-04-18
**Status:** Accepted

## Context

Coolify builds Docker images on the same machine that runs the apps. For heavy builds (Next.js with many pages, Rust projects, Node projects with large dep trees), this spikes CPU/RAM and can disrupt running services on `raccoonnest-main`.

Want pay-as-you-go cost model, not monthly subscriptions.

## Decision

**Default build strategy:**

- **Public repos:** GitHub Actions builds → pushes to GHCR → Coolify pulls image and deploys. Free for public repos, unlimited minutes.
- **Private repos:** GitHub Actions → pushes to Forgejo registry → Coolify pulls. Uses GitHub's 2000 free private minutes/month; if exceeded, migrate builds to Forgejo Actions (self-hosted).
- **3rd-party GitHub repos without CI:** build on laptop, push to Forgejo registry, Coolify pulls.
- **Fallback:** if none of the above work, Coolify builds locally with hard caps: 2 CPU / 2 GB RAM / 30 min timeout.

## Consequences

### Positive

- Running services unaffected by build spikes
- Zero ongoing subscription cost (GHCR public = free; Forgejo self-hosted = free)
- Rollback is just re-deploying an older image tag
- Builds can happen from anywhere, not just home

### Negative

- Slightly more setup per repo (`.github/workflows/docker.yml` + GHCR permissions)
- Image is built against GitHub Actions runner environment, not target; generally fine for Linux/amd64 but watch for arch issues

### Neutral

- Keeps pay-as-you-go alignment (matches OpenAI, B2, ISP — all usage-based)

## Alternatives considered

- **Dedicated small VPS for builds** — adds ~€4/month and separate infra to maintain
- **Coolify local with caps only** — simpler but disrupts services under load
- **Drone CI self-hosted** — another tool to maintain; Forgejo Actions reaches same outcome

## Related

- Runbook: `60-runbooks/deploy-personal-site.md` — reference implementation using this pattern
