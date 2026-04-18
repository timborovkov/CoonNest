# The RaccoonNest plan

This folder is the implementation plan: prioritized, step-by-step guides for how I'm going to set up RaccoonNest — the shopping lists, the architecture, the hardware inventory, the network topology, the service-by-service setup runbooks, the decisions and the failsafes.

It's written before anything is built. Everything here reflects intent, not reality. Once a phase actually ships on real hardware, the post-implementation writeup lives in [`../docs/`](../docs/), and verified artifacts get promoted out of [`../examples/`](../examples/).

## Where to start

Read [`00-architecture.md`](./00-architecture.md) top-to-bottom. It's the master document — goals, architecture, priority tiers (P1 → P4), shopping lists, cost summary, risks, succession plan. Every other file in this folder is referenced from there.

Then follow the priority tiers in order. Each tier points you at the runbooks needed to execute it.

## Contents

- [`00-architecture.md`](./00-architecture.md) — **THE plan.** Goals, design principles, architecture, priority tiers, shopping lists, phases, cost summary, risks, succession.
- [`10-hardware/`](./10-hardware/) — per-box hardware inventory (specs, serials, MACs, BIOS versions, physical locations).
- [`20-setup/`](./20-setup/) — pre-install notes, BIOS settings, day-of-install checklist.
- [`30-services/`](./30-services/) — canonical service + port registry. Grep this before picking a port.
- [`35-guest-access/`](./35-guest-access/) — patterns for granting friends / collaborators / clients access.
- [`40-network.md`](./40-network.md) — router config, DHCP reservations, Tailscale tailnet, Cloudflare zones, firewall posture.
- [`50-credentials.md`](./50-credentials.md) — where secrets live (Vaultwarden / VeraCrypt USB / sealed envelope) and what the inventory is. **No actual secret values.**
- [`60-runbooks/`](./60-runbooks/) — operational procedures: full setup, backup, restore, deploy a new service, replace a box, succession, 40+ more. Each tier in `00-architecture.md` links to the runbooks needed to execute it.
- [`70-decisions/`](./70-decisions/) — Architecture Decision Records (ADRs). Why we picked X over Y.
- [`80-postmortems/`](./80-postmortems/) — incident postmortem template (nothing has happened yet; lives here so the template is in place before it's needed).

## Conventions

- **Placeholders.** Generic prose uses `<primary-domain>`, `<secondary-domain>`, `<your-inbox>`, `<tailnet>`, `${STATIC_IP}`, `${MAC}`. Replace with your own values when executing. The author's own values appear inside **"In my implementation"** callouts where they matter.
- **Priority tiers.** P1 (main box operational + core services + backups) → P2 (AI box) → P2.5 (sandboxed agent) → P3 (nice-to-haves like UPS, crypto, recovery USBs) → P4 (optional apps). Don't start a tier before the one below it is green.
- **Verification gates.** Every phase in `00-architecture.md` ends with a "Done When" checklist. Don't move on until you can tick all of it.
