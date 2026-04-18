# ADR 009: Trezor Safe 3 as the hardware wallet

**Date:** 2026-04-18
**Status:** Accepted

## Context

Need a hardware wallet for BTC, ETH + ERC-20, Solana. Top picks: Trezor Safe 3 vs Ledger Nano S Plus. Both ~€80.

## Decision

**Trezor Safe 3.** Buy direct from `trezor.io`.

## Rationale

- **Fully open-source firmware** (Ledger's is closed). For a security device, auditability matters.
- **EAL6+ Secure Element** with open-source-friendly terms (no NDA restrictions on Trezor's chip usage)
- **2025-2026 track record:** Ledger had the January 2026 Global-e payment processor breach and the 2023 Ledger Recover controversy (the firmware "key escrow" option that seeded distrust). Trezor's track record is cleaner.
- **Native BTC / ETH / Solana support** via Trezor Suite
- **Open Shamir Secret Sharing option** for advanced backup (12-of-N shard recovery), though 12-word seed is fine for our use

## Consequences

### Positive

- Keys never touch RaccoonNest (device never plugs into it)
- Compromised laptop can't sign transactions without physical button press
- Auditable firmware — security researchers can verify

### Negative

- **Monero not practical on Trezor Safe 3** — works only via Monero CLI with awkward integration. If Monero is held, track via public address + view key; sign via dedicated air-gapped laptop.
- USB-only (no Bluetooth). Slightly less convenient than Ledger Nano X, but Bluetooth is attack surface we don't need.

### Neutral

- Trezor Suite is the primary UI; MetaMask / Phantom work as alternatives for DeFi/dApps with Trezor as signer

## Supply chain safety

- **Buy ONLY from `trezor.io`.** Never Amazon, never eBay. Pre-initialized devices from third parties have leaked keys in documented attacks.
- Verify tamper-evident packaging before opening
- Verify firmware signature on first install (Trezor Suite does this automatically)

## Alternatives considered

- **Ledger Nano S Plus / Nano X** — closed-source firmware; Global-e breach; Ledger Recover controversy
- **Coldcard** (Bitcoin only) — doesn't cover ETH / Solana
- **Keystone** — good device but less ecosystem support
- **Seed phrase on paper + software wallet signing** — rejected: software wallet on any compromised machine = loss

## Related

- ADR 004 — Rotki read-only
- Runbook: `60-runbooks/crypto-wallet-safety.md`
