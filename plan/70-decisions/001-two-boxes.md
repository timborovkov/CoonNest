# ADR 001: Two-box architecture

**Date:** 2026-04-18
**Status:** Accepted

## Context

RaccoonNest needs to provide always-on personal infrastructure (cloud, VPN, hosting, backups) AND local AI compute (LLMs, image gen, voice). These have different lifecycles, power profiles, and reliability needs:

- **Infra** wants: cheap, low-power (10W idle), boring, always running
- **AI** wants: GPU, lots of power (70W+ idle, 350W+ under load), upgradeable, occasional restarts

Putting both on one box means:
- Overpaying for the infra role (GPU machine always on)
- Infra disruptions when tinkering with AI
- Harder to swap/upgrade GPU without taking everything down

## Decision

Two physical boxes:

- **`raccoonnest-main`** — used mini PC (Lenovo M720q class), ~€100-180, i5 8th gen+, no GPU. Runs infrastructure: Coolify controller, Immich, Syncthing, Forgejo, Cal.com, OpenClaw, Rotki, Paperless, monitoring, backups, Cloudflare Tunnel.
- **`raccoonnest-ai-1`** — used SFF workstation + GPU, ~€464-818 total (with 3060). Runs AI services: Ollama, Open WebUI, ComfyUI, Whisper, TTS, Jupyter.

Both always on. Both on Tailscale. Coolify on `raccoonnest-main` manages deployments to both.

Optional third box (`raccoonnest-agent`, P3 upgrade) if OpenClaw sandboxing on `raccoonnest-main` proves insufficient.

## Consequences

### Positive

- Failure isolation: GPU dies → infra keeps working
- Lifecycle separation: swap GPU without disrupting backups/services
- Incremental purchase: buy main first (P1), AI when funds allow (P2)
- Power efficiency for the always-on workloads
- Room to grow: more AI boxes added as servers in Coolify (`raccoonnest-ai-2`, etc.)

### Negative

- Two boxes to maintain (Ubuntu updates on both, two sets of drives)
- Backups more complex (rsync from ai-1 → main nightly for restic coverage)
- Slightly more upfront cost than consolidating on one box

### Neutral

- Subdomain plan reflects two-box split (`ollama-chat.<primary-domain>` → ai-1, `<primary-domain>` → main)

## Alternatives considered

- **Single powerful box** — rejected: lifecycle mismatch, overpaying for infra role
- **NAS + separate AI box** — rejected: NAS adds cost without replacing need for a Linux general-purpose infra machine (see ADR in backlog re: WD My Cloud consideration, which also fails on write speed + discontinued software)
- **VPS for infra + home GPU box** — rejected: defeats the "home cloud" premise, ongoing monthly cost
