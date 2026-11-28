# ADR 007: Vaultwarden as the password manager

**Date:** 2026-04-18
**Status:** Accepted

## Context

Need a password manager. Considered:
- Hosted Bitwarden (bitwarden.com) — free tier is plenty, ~€10/year for Premium
- Self-hosted Vaultwarden — fully free, same clients
- Stick with Chrome / Apple Keychain — status quo, not really a dedicated PM
- 1Password — costs money, closed source

Preference: no monthly SaaS fees, open source, own infrastructure.

## Decision

**Self-hosted Vaultwarden.** Deploy via Coolify on `raccoonnest-main` at `https://raccoonnest-main.<tailnet>.ts.net:8100` through Tailscale Serve.

## Consequences

### Positive

- Zero SaaS cost
- All data in RaccoonNest's backup stack (`app-data` tag, 36-month monthly retention on `vault` path)
- Bitwarden clients work natively against Vaultwarden; no lock-in
- Full control over admin config, push notifications, SMTP via own Resend

### Negative

- Vaultwarden must be highly reliable — a password manager you can't reach is an emergency
- Chicken-and-egg at bootstrap: new vault deployment requires admin token you don't have yet in vault
- Client offline cache (30+ days) mitigates short outages, but long ones are painful

### Mitigations

- Vaultwarden backed up in both local restic AND B2 restic under `app-data`, with 36-month retention
- Quarterly encrypted JSON export to VeraCrypt USB in backpack (cold backup independent of RaccoonNest)
- Printed master password + admin token in sealed envelope at home
- Clients (laptop browser, phone app) cache vault locally for 30+ days of offline access
- If Vaultwarden totally dies: stand up new instance, import from backup JSON

### Neutral

- Decided to NOT use hosted Bitwarden even as a temporary bridge — migrating existing Chrome/Keychain passwords directly into Vaultwarden avoids a double migration later

## Alternatives considered

- **Hosted Bitwarden** — lower effort, but permanent recurring dependency and cost
- **1Password** — closed source, ongoing cost
- **KeePassXC alone (no sync)** — manual sync across devices too friction-heavy
- **Pass (Unix pass)** — great for devs, not great for phone auto-fill

## Related

- Runbooks: `60-runbooks/vaultwarden-setup.md`, `60-runbooks/bitwarden-migration.md`, `60-runbooks/bitwarden-cold-backup.md`
