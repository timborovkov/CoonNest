# Hardware: `raccoonnest-main`

**Last updated:** 2026-04-18 (template — fill in after purchase)

## Specs

| Field | Value |
|---|---|
| Model | _(e.g., Lenovo ThinkCentre M720q)_ |
| CPU | _(e.g., Intel i5-8500T, 6C/6T)_ |
| RAM | _(e.g., 16 GB DDR4)_ |
| OS drive | _(e.g., 256 GB NVMe)_ |
| Data drive | _(e.g., 1 TB SATA SSD internal bay)_ |
| Backup drive | _(e.g., 2 TB external USB 3 HDD)_ |
| Network | 1 Gbps ethernet |
| Power draw idle | ~10W |
| Purchased | _(date)_ |
| Purchase price | _(€)_ |
| Purchase source | _(Okidoki listing URL / seller contact)_ |
| Serial number | _(record for warranty + theft recovery)_ |
| BIOS version | _(check + note after setup)_ |

## Physical location

_Where exactly does it sit in the apartment? (e.g., "on the shelf above the desk, behind the monitor")_

## Network

- DHCP reservation: `192.168.1.50`
- MAC address: _(private, in `raccoonnest-config.json`)_
- Ethernet cable length: _(e.g., 2m Cat 6)_

## Power

- P1: directly to wall outlet
- P3: surge strip → smart plug A (Shelly Plug S at `192.168.1.60`) → UPS A (APC BX950MI) → box

## BIOS settings confirmed

- [ ] AC Power Recovery: Always On
- [ ] Wake on LAN: disabled
- [ ] Secure Boot: enabled (optional, re-enabled post-Ubuntu install)
- [ ] Virtualization (VT-x): enabled
- [ ] CPU power management / C-states: enabled
- [ ] BIOS password set — recorded in Vaultwarden as `bios-main`
- [ ] Boot from USB/network disabled after Ubuntu install

## Installed software (snapshot)

High-level only. Canonical inventory lives in `plan/30-services/` and `plan/00-architecture.md`.

- Ubuntu Server 24.04 LTS
- Docker + Coolify
- Tailscale (with SSH)
- restic (backup)
- Vaultwarden (password manager)
- Immich, Syncthing, Paperless, Cal.com, Forgejo, Rotki, OpenClaw (sandboxed), monitoring stack

## Known issues / quirks

_(log hardware-specific quirks as discovered — e.g., "NVMe runs hot; needs thermal pad under M.2 heatsink")_

## Warranty / support

- Warranty expires: _(date if applicable)_
- Seller contact (if warranty issue arises): _(from purchase)_

## Related

- [`10-hardware/raccoonnest-ai-1.md`](./raccoonnest-ai-1.md)
- [`60-runbooks/full-setup-main.md`](../60-runbooks/full-setup-main.md)
- [`60-runbooks/replace-raccoonnest-main.md`](../60-runbooks/replace-raccoonnest-main.md)
