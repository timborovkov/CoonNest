# Runbook: Crypto Wallet Safety (Trezor Safe 3 + Rotki)

**Last updated:** 2026-04-18
**Critical rule:** 🚨 **NEVER put private keys, seed phrases, or signing capability on RaccoonNest.** 🚨

## The hard rules

1. **Seed phrase never touches a computer.** Not typed, not photographed, not stored in Vaultwarden.
2. **Trezor never connects to RaccoonNest.** Only to your laptop, when sending funds.
3. **Rotki tracks via public addresses only.** It cannot send and is never given private keys or spend-capable API keys.
4. **Buy only from `trezor.io`.** Supply-chain attacks on hardware wallets are real.

## Step 1: Buy Trezor Safe 3

- Go directly to `trezor.io` → Safe 3 → Buy
- Ship to your home address
- When it arrives: verify tamper-evident packaging intact before opening

## Step 2: Initialize on a clean laptop

1. Connect Trezor to laptop via USB
2. Install Trezor Suite (desktop app) from `trezor.io/trezor-suite` — verify SHA256 against published checksum
3. Follow on-device prompts:
   - Install firmware (only if device is new — otherwise suspicious)
   - Create new wallet → 12-word or 20-word recovery seed (20-word Shamir optional; 12 is simpler)
   - **Write seed on paper with pen as you go** — seed words shown one by one on Trezor screen
   - Device asks you to confirm words back → do so on device
   - Set PIN (6+ digits, memorize)
   - Optional passphrase (25th word) — adds plausible deniability but +1 thing to remember. Skip for now; add later if you want.
4. Name device: "RaccoonNest"

## Step 3: Secure the seed

Two copies, two locations.

**Copy 1 — home:**
- Paper seed in sealed envelope
- OR ideally: stainless steel plate (Cryptotag, Billfodl, or DIY with metal punch)
- Hidden somewhere in your apartment — NOT obvious, NOT in a drawer labeled "important"

**Copy 2 — off-site:**
- Options: sealed envelope at parents' house / sibling's / bank safe deposit box
- Steel plate is better for long-term (survives fire/flood)

**Never:**
- Photograph
- Type anywhere digital
- Share even partial words
- Store in Vaultwarden or any cloud

## Step 4: Add supported chains in Trezor Suite

Trezor Safe 3 supports (for our use):

### Bitcoin (BTC)
- Trezor Suite → Accounts → Add Account → Bitcoin
- Derive a Legacy, SegWit, or Taproot account (SegWit / `bc1q...` addresses are standard choice)
- Save receive address in Rotki

### Ethereum + ERC-20
- Add Account → Ethereum
- Single address handles ETH + all ERC-20 tokens
- Save receive address in Rotki

### Solana
- Add Account → Solana
- Save receive address in Rotki

### Monero ⚠️
**Not supported on Trezor Safe 3 for active use.** Monero's approach to stealth addresses and ring signatures makes hardware wallet support complex. Monero + Trezor works via Monero CLI with specific flags, but it's fragile and not recommended.

**If you hold Monero:** keep it on a dedicated air-gapped laptop running Monero GUI. That laptop never connects to the internet except for blockchain sync. Not worth doing for RaccoonNest's purposes — document as "use a separate offline machine if needed" and move on.

## Step 5: Export public info for Rotki

For Rotki to track balances without keys, it needs public identifiers.

### BTC — xpub (extended public key)
- Trezor Suite → Accounts → Bitcoin → ... menu → Show Public Key (XPUB)
- Copy the `xpub...` or `zpub...` string
- This is **public** — safe to store. Do NOT share spending keys.

### ETH — address
- Copy `0x...` receive address

### Solana — address
- Copy Solana public key

## Step 6: Rotki setup

Rotki deployed per the main plan (Coolify on `raccoonnest-main`, Tailnet-only at `raccoonnest-main.<tailnet>.ts.net:4030`).

First access:
1. Set a strong password (Rotki encrypts local DB)
2. Accounts → Blockchain Accounts → add:
   - Bitcoin: paste xpub
   - Ethereum: paste address
   - Solana: paste address
3. Rotki fetches balances via public APIs
4. Optional: Exchange accounts — for Binance/Kraken/etc, create **read-only** API key, paste. Rotki imports transactions.

## Step 7: Sending funds (NEVER via RaccoonNest)

When you need to send crypto:

1. Fetch Trezor from drawer / safe
2. Plug into your **laptop** (not RaccoonNest)
3. Open **Trezor Suite** for BTC/ETH/SOL native sending
4. OR open **MetaMask with Trezor connected** for ETH + DeFi
5. OR **Phantom with Trezor** for Solana dApps
6. Construct transaction in software
7. **Verify transaction details on Trezor screen** (addresses, amounts) before confirming with physical button press
8. Trezor signs internally, returns signed tx
9. Laptop broadcasts
10. Unplug Trezor, back to storage

## Step 8: DeFi + dApp interactions

For anything beyond send/receive (NFTs, DEX swaps, staking):

- Use MetaMask or Rabby on laptop with Trezor as signer
- **Always verify on Trezor's screen** what you're signing — addresses, amounts, contract calls
- If Trezor shows something unexpected (a different address than you pasted): REJECT. Malware can swap the address in software; Trezor's screen is the trusted source.

## Step 9: Recovery drill

Once a year, verify you can actually recover:

1. Wipe a test Trezor (or use the recovery check feature in Trezor Suite)
2. Walk through the "restore from seed" flow
3. Enter seed from paper/steel
4. Verify recovered wallet matches (same addresses appear)
5. Don't actually complete the restore on your primary device — just confirm the seed is valid

OR: use Trezor Suite's "Check Recovery Seed" feature which does this without actually wiping.

## Verification

- [ ] Trezor initialized, PIN set, seed written on paper
- [ ] Seed stored in two physical locations (apartment + off-site)
- [ ] Paper/steel copies verified match (do this once, immediately, before funding)
- [ ] Rotki tracking BTC, ETH, SOL via public info
- [ ] First test transaction sent and received successfully
- [ ] Rotki reflects the transaction
- [ ] Calendar reminder set for annual seed recovery drill

## Maintenance

- **Annually:** seed recovery drill
- **Annually:** check firmware updates — apply only after reading release notes
- **Ad-hoc:** before sending large amounts, re-verify you're sending to the correct address (phishing/address-poisoning is the top attack vector in 2026)

## Related

- [`mount-vault.md`](./mount-vault.md) — LUKS vault SSD
- [`plan/80-postmortems/`](../80-postmortems/) — record any near-misses or close calls
