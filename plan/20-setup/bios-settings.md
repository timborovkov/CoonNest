# BIOS Settings

Canonical BIOS configuration for both box classes. Apply during first boot, before Ubuntu install.

Different vendors use different menus. These settings are Lenovo ThinkCentre / Dell OptiPlex / HP EliteDesk compatible with minor wording differences.

## All RaccoonNest boxes (shared settings)

### Power Management

- **AC Power Recovery / After Power Loss: Always On** — critical. After any power outage, box auto-boots without intervention.
- **Wake on LAN: Disabled** (we don't need it; also reduces idle power slightly)
- **CPU C-states: Enabled** (power savings when idle)
- **Deep Sleep (S5): Disabled** (we want fast boot, not deep sleep modes)

### Security

- **BIOS password: Set** — record in Vaultwarden as `bios-<boxname>`
- **Admin password separate from user password** (if vendor distinguishes)
- **Boot from USB/network: Disabled** after Ubuntu is installed (re-enable temporarily if you need to reinstall)
- **Secure Boot: Enabled** (with exceptions — see per-box section)

### CPU Features

- **Intel VT-x / AMD-V (Virtualization): Enabled** — needed for Docker's virtualization layer
- **VT-d / AMD IOMMU: Enabled** — helpful for future PCIe passthrough if ever needed
- **Hyper-Threading / SMT: Enabled**

### Boot

- **Boot mode: UEFI only** (don't use CSM/Legacy)
- **Boot order:** Ubuntu first, then disabled other options

### Miscellaneous

- **Onboard audio: Disabled** (saves a tiny bit of power; not used)
- **Onboard Wi-Fi / Bluetooth: Disabled** on main and AI boxes (ethernet-only policy)
- **Unused USB ports: Leave enabled** (we use USB for backup drive, installer, Recovery USB)

## `raccoonnest-main` specific

No additional overrides. Standard settings above.

## `raccoonnest-ai-1` specific

### Secure Boot exception

- **Secure Boot: Disabled**

NVIDIA's proprietary kernel module isn't signed with a key Ubuntu's Secure Boot trusts by default. You can Mok-sign it yourself, but it's fragile and breaks with every driver update. Disabling Secure Boot on the AI box is the pragmatic choice. The main box keeps it enabled.

### Additional settings for GPU

- **PCIe slot configuration:** x16 for the GPU slot (not x8x8 split unless you have two GPUs)
- **Above 4G Decoding: Enabled** (required for modern GPUs to use >4GB VRAM addressable)
- **Resizable BAR / SAM: Enabled** (small performance boost on RTX 30-series and newer)

### Cooling

- **Fan profile: Standard or Performance** (not Silent — GPU generates heat)
- **CPU fan curve:** verify it ramps up aggressively past 70°C
- **GPU fan: let GPU control itself** (BIOS doesn't touch GPU fan)

## Recording what you set

After applying, update the hardware doc with a checklist:

- [`plan/10-hardware/raccoonnest-main.md`](../10-hardware/raccoonnest-main.md) — "BIOS settings confirmed" section
- [`plan/10-hardware/raccoonnest-ai-1.md`](../10-hardware/raccoonnest-ai-1.md) — same

Take a phone photo of the BIOS version screen. BIOS versions matter when troubleshooting odd behavior later.

## Firmware updates

### Before first install

Check vendor website for latest BIOS. Update BEFORE Ubuntu install if a significant update is available. Fewer problems that way than debugging post-install.

### Ongoing

- `fwupdmgr` (Linux firmware manager) handles most vendor firmware updates without rebooting to a BIOS flasher — install post-setup: `sudo apt install fwupd && sudo fwupdmgr refresh && sudo fwupdmgr get-updates`
- Check monthly. Uncommon to have updates, but when they come they can be important (e.g., Intel CSME security patches)

## Related

- [`pre-install-checklist.md`](./pre-install-checklist.md)
- [`../60-runbooks/full-setup-main.md`](../60-runbooks/full-setup-main.md)
- [`../60-runbooks/full-setup-ai.md`](../60-runbooks/full-setup-ai.md)
