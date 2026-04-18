# Pre-Install Checklist

**Last updated:** 2026-04-18

Before you start the full-setup runbook, have all of this ready. Saves you from mid-install runs to the store or mid-install digging through Cloudflare.

## Hardware ready

### For `raccoonnest-main` install day

- [ ] Mini PC assembled with data SSD in internal bay
- [ ] Monitor + HDMI cable nearby
- [ ] USB keyboard
- [ ] External USB backup drive plugged into box
- [ ] Ethernet cable from router to box
- [ ] Ubuntu Server 24.04 LTS installer USB (verify SHA256 after flashing)
- [ ] Power outlet reachable

### For `raccoonnest-ai-1` install day

- [ ] Desktop with GPU installed, PCIe power cables seated
- [ ] NVMe data drive installed
- [ ] Monitor + HDMI (connected to motherboard, NOT GPU, until drivers installed)
- [ ] USB keyboard
- [ ] Ethernet cable
- [ ] Ubuntu Server installer USB
- [ ] Power outlet with sufficient headroom (3060 ~400W peak, 3090 ~500W peak — surge strip OK)

## Accounts ready

- [ ] GitHub account `timborovkov` with SSH keys set up on laptop
- [ ] Tailscale account logged in on laptop + phone
- [ ] Cloudflare account, both zones (`<primary-domain>`, `<secondary-domain>`) already moved from Namecheap DNS — **OR** plan to do this early in P1
- [ ] Backblaze B2 account + bucket `tim-raccoonnest-backup` created
- [ ] Resend account + `<primary-domain>` verified as sending domain
- [ ] OpenAI API key generated
- [ ] Namecheap still holds domain registrations (DNS moved to Cloudflare; registrar unchanged)

## Credentials prepared (for recovery USB or bootstrap)

- [ ] `age` keypair generated, private key in three places (Vaultwarden, backpack USB, paper)
- [ ] Strong passphrases generated for:
  - [ ] restic repo
  - [ ] LUKS (data drives, backup drive, vault SSD)
  - [ ] Vaultwarden master
  - [ ] Coolify admin (once Coolify up)
  - [ ] All BIOS passwords
- [ ] All of the above recorded in Vaultwarden (or paper until Vaultwarden is up)

## Network prepared

- [ ] Router admin access confirmed (login works)
- [ ] Planned DHCP reservations noted in [`40-network.md`](../40-network.md)
- [ ] Business internet / static IP delivered (if doing fresh install on new connection)
- [ ] Static IP noted in `raccoonnest-config.json`

## Software choices locked in

- [ ] Primary domain: `<primary-domain>` — confirmed registered
- [ ] Secondary domain: `<secondary-domain>` — confirmed registered
- [ ] Destination email (your real inbox) confirmed reachable
- [ ] Hostname for main box: `raccoonnest-main` (locked)
- [ ] Hostname for AI box: `raccoonnest-ai-1` (locked; AI box number increments later if adding)

## Time budget

- Full fresh install of `raccoonnest-main` with all P1 services: **full afternoon, ~4-6 hours**
- Adding `raccoonnest-ai-1`: **3-4 hours** additional
- OpenClaw sandboxed setup (P2.5): **2-3 hours** additional

Don't start if you only have an hour; hit a natural stopping point between phases.

## "Things I've learned to check twice"

- Serial numbers recorded on paper/Vaultwarden BEFORE installing (in case of theft, insurance wants these)
- Taking phone photos of original packaging + invoices (keep for accounting / warranty / tax)
- Writing down actual MAC addresses after first boot — needed for router DHCP reservation
- Confirming Secure Boot state before LUKS (some motherboards require disabling it)

## Related

- [`bios-settings.md`](./bios-settings.md)
- [`../60-runbooks/full-setup-main.md`](../60-runbooks/full-setup-main.md)
- [`../60-runbooks/full-setup-ai.md`](../60-runbooks/full-setup-ai.md)
