# Runbook: Succession & Handover

**Last updated:** 2026-04-18

Grim but responsible. Documents how a trusted person gets access if you become incapacitated or die.

## The trusted person

Pick one. Partner, sibling, close friend, lawyer — someone who:
- You'd genuinely trust with your photos, documents, finances
- Is minimally tech-aware (doesn't need to be a sysadmin, but shouldn't fear a terminal entirely)
- Lives close enough to physically reach the sealed envelope OR can receive instructions to find it

Record their name + contact in `plan/50-credentials.md` under "Successor" (just name and phone — no secrets).

## Brief the successor once

Have a direct conversation. They should know:
1. You have a home server called RaccoonNest that holds photos, documents, finances
2. If something happens to you, they can use it to get to that data
3. The starting point is a sealed envelope at your apartment
4. Instructions inside the envelope explain everything else
5. The code is public at `github.com/timborovkov/raccoon-nest`
6. They can ask someone technical (friend, relative, you can name-drop a specific friend) for help

Don't overwhelm them. They don't need to know `restic`. They just need to know **there's an envelope and instructions**.

## The sealed envelope at home

Physical envelope, sealed, stored somewhere:
- Obvious enough that a successor can find it ("my desk drawer, top-left compartment")
- Not obvious to a random burglar

Envelope label: "RaccoonNest Emergency — [Tim Borovkov] — instructions inside"

## Envelope contents

A printed letter with **everything needed to recover access**. Update every 6 months.

### Template

```
RaccoonNest Emergency Recovery Instructions
========================================
For: Tim Borovkov (<your-inbox>)
Last updated: 2026-XX-XX

If you are reading this because something happened to me, I'm sorry.
Here is how to access my important data and take appropriate action.

====================================
1. WHAT RACCOONNEST IS
====================================

RaccoonNest is my home server. It holds:
- Photos and videos (for you/family)
- Documents: contracts, legal papers, tax records
- Business/company records (see accountant contact below)
- Personal finance data

The hardware is a small mini PC in my apartment (usually near
<location>) labeled "raccoonnest-main," plus a larger desktop labeled
"raccoonnest-ai-1" nearby.

====================================
2. IMMEDIATE STEPS
====================================

2a. Do NOT disconnect or power off the boxes. They're self-maintaining.

2b. Contact my accountant for any business/company matters:
    <Accountant name, email, phone>

2c. Contact <technical friend> for help with the technical side:
    <Friend name, email, phone>
    They can read the rest of this envelope and do the recovery with you.

====================================
3. ACCOUNTS TO ACCESS
====================================

My personal email: <your-inbox>
  - Hosted at: <provider>
  - Login info: on the back of this letter, in section 7

Vaultwarden (password manager):
  - URL: https://raccoonnest-main.<tailnet>.ts.net:8100
  - Master password: on the back of this letter

Once you log into Vaultwarden, you have access to all other accounts:
bank, government portals, etc.

====================================
4. DATA ON RACCOONNEST
====================================

Photos and videos: accessible via the Immich app on any iPhone/Android.
  - Install app
  - Server URL: https://photos.raccoonnest-main.<your-tailnet>.ts.net
    (only reachable on the Tailscale VPN — see section 6)
  - Credentials: on the back of this letter

Documents: accessible via Paperless-ngx at https://receipts.<primary-domain>
  - Login: <email>
  - Password: on the back of this letter

Full backup of everything is at Backblaze B2 (cloud):
  - Account: <email>
  - To restore: see github.com/timborovkov/raccoon-nest → plan/60-runbooks/

====================================
5. CRYPTO (if any)
====================================

I hold a small amount of crypto. The hardware wallet (Trezor device)
is stored at: <location>

The seed phrase (12-20 words) is written on paper and stored at:
<location, e.g. "safe-deposit box at a bank">

Do NOT rush. Crypto can be transferred whenever — no expiry. Let
<technical friend> help when ready.

====================================
6. TAILSCALE VPN (for reaching most of RaccoonNest)
====================================

Most services are inside a VPN I set up called Tailscale.

To access:
1. Install Tailscale app: tailscale.com
2. Use the successor account and access grant listed in this kit.
3. You can now reach raccoonnest-main.<tailnet>.ts.net:2283 etc.

====================================
7. CREDENTIALS (on back)
====================================

<LIST OF CREDENTIALS — filled in by hand, rewritten quarterly>

  Personal email login: <email> / <password>
  Vaultwarden master password: <password>
  Immich login: <email> / <password>
  Paperless login: <email> / <password>
  Tailscale recovery contact: <email / offline MFA location>
  
  Age private key (hex string):
  <the full AGE-SECRET-KEY-1... string>
  
  LUKS passphrases for data drives:
  - raccoonnest-main: <passphrase>
  - raccoonnest-ai-1: <passphrase>
  - vault SSD: <passphrase>
  
  Backblaze B2 account: <email> / <password>
  
  BIOS passwords:
  - raccoonnest-main: <password>
  - raccoonnest-ai-1: <password>

====================================
8. WHAT TO DO WITH RACCOONNEST ITSELF
====================================

After you've gotten what you need:

Option A: Keep it running for a while (low cost, keeps data accessible).
  It maintains itself. Just don't touch it.

Option B: Shut it down and decommission.
  <technical friend> can help. Procedure in
  github.com/timborovkov/raccoon-nest → plan/60-runbooks/

====================================
9. QUESTIONS?
====================================

I wrote extensive docs at github.com/timborovkov/raccoon-nest —
everything is explained there.

Contact <technical friend> for help. Their phone number is at the
top of section 2.

I'm sorry this fell to you. Thank you.

— Tim
```

## Quarterly maintenance

Every 3 months (same schedule as Recovery USB rebuild):
1. Print fresh envelope letter
2. Verify all credentials current
3. Swap in new envelope, shred old

## Vaultwarden emergency access

In addition to the envelope, configure Vaultwarden's built-in emergency access:

1. Vaultwarden → Settings → Emergency Access → Invite
2. Trusted person's email
3. Wait time: 7 days (they trigger → wait → auto-grant)
4. Send them the invitation; they accept

This gives them digital-only access path. Envelope is backup for "they can't access internet" scenarios.

## Tell your accountant

Your accountant (business/company representative) should know:
- Paperwork for 7 years is in Paperless-ngx
- Financial data in: Rotki (crypto) + wherever you track fiat
- Successor name + contact

So accountant isn't scrambling when needed.

## Legal considerations

Every country has inheritance laws. Consult a lawyer about:
- Digital asset inheritance
- Whether your company/entity data/domain/infrastructure passes to heir correctly
- Whether you want a formal "digital will"

At minimum: make sure your will/estate includes reference to "RaccoonNest and the sealed envelope at <address>."

## Test once

The hardest part is making sure the envelope is actually usable. One test:
- Ask a **different** trusted friend (not your primary successor) to try following the envelope instructions for one specific task (e.g., "retrieve photo of X from last summer")
- Watch them struggle — those struggles tell you what's unclear in the envelope
- Update envelope

## Related

- [`bitwarden-cold-backup.md`](./bitwarden-cold-backup.md) — backup cycle aligned
- [`recovery-usb-rebuild.md`](./recovery-usb-rebuild.md) — quarterly cadence aligned
- [`../50-credentials.md`](../50-credentials.md) — successor name recorded
