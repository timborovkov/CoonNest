# ADR 004: Rotki for crypto portfolio tracking (read-only)

**Date:** 2026-04-18
**Status:** Accepted

## Context

Want portfolio visibility (balances, PnL, tax reports) across BTC, ETH + ERC-20, Solana. Optionally tracking exchange holdings too.

The obvious-but-wrong path: a hot wallet on RaccoonNest (MetaMask server, keystore file, etc.) with spend capability so I can send from anywhere.

## Decision

**Rotki on `raccoonnest-main`, read-only.** Sending funds requires a Trezor Safe 3 on my laptop, never on RaccoonNest.

- Rotki gets: BTC xpub (extended public key), ETH address, Solana address, read-only exchange API keys
- Rotki cannot sign transactions — by design
- All signing happens off-box: laptop + Trezor Suite / MetaMask / Phantom

## Consequences

### Positive

- RaccoonNest compromise = no crypto loss, because there are no keys there
- Full portfolio visibility + tax reports still available
- Rotki backed up under `financial` retention alongside Paperless receipts and future invoicing data

> **In my implementation.** Estonian OÜ bookkeeping rules require 7 years of financial-record retention. That's satisfied by the `financial` restic tag keeping the latest full snapshot continuously (dedup'd), plus 12 months of monthly snapshots for rollback — I don't need 84 historical copies of every line item.

### Negative

- Can't "send crypto from my phone" without physical Trezor + laptop
- Monero not practically supported on Trezor Safe 3 (tracked via public address + view key only, if held)

### Neutral

- Explicit tradeoff: less convenience in exchange for hard security boundary

## Alternatives considered

- **Hot wallet on RaccoonNest** — rejected: single credential compromise = total loss
- **Exchange-only (no self-custody)** — rejected: defeats the point of holding crypto
- **Multi-sig without hardware wallet** — rejected: more operational complexity without matching hardware-wallet security

## Related

- ADR 009 — Trezor Safe 3 pick
- Runbook: `60-runbooks/crypto-wallet-safety.md`
