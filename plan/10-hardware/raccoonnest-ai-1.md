# Hardware: `raccoonnest-ai-1`

**Last updated:** 2026-04-18 (template — fill in after purchase)

## Specs

| Field | Value |
|---|---|
| Model | _(e.g., Dell Precision 3640)_ |
| CPU | _(e.g., Intel i7-10700, 8C/16T)_ |
| RAM | _(e.g., 32 GB DDR4 ECC)_ |
| OS drive | _(e.g., 500 GB NVMe Samsung 980)_ |
| Data drive | _(e.g., 2 TB NVMe for models)_ |
| GPU | _(e.g., NVIDIA RTX 3060 12 GB)_ |
| PSU | _(e.g., 500W 80+ Gold — upgrade path if moving to 3090)_ |
| Network | 1 Gbps ethernet |
| Power draw idle | ~70W (with GPU) |
| Power draw load | ~400W (3060 full load) / ~500W (3090 full load) |
| Purchased | _(date)_ |
| Purchase price | _(€)_ |
| Purchase source | _(Okidoki listing URL / seller contact)_ |
| Serial number | _(record for warranty + theft recovery)_ |
| BIOS version | _(check + note after setup)_ |

## Physical location

_(e.g., "next to raccoonnest-main on the same shelf, left side")_

## Network

- DHCP reservation: `192.168.1.51`
- MAC address: _(private, in `raccoonnest-config.json`)_

## Power

- P1: directly to wall outlet
- P3: surge strip → smart plug B (Shelly Plug S at `192.168.1.61`) → UPS B (APC BR1500MI) → box

⚠️ GPU under load can pull 350W+ (3090). Confirm PSU is at least 750W before installing 3090.

## BIOS settings confirmed

- [ ] AC Power Recovery: Always On
- [ ] Wake on LAN: disabled
- [ ] Secure Boot: **disabled** (NVIDIA kernel modules complicate it)
- [ ] Virtualization (VT-x): enabled
- [ ] CPU power management / C-states: enabled
- [ ] BIOS password set — recorded in Vaultwarden as `bios-ai-1`

## Thermals

- GPU idle: _(typical X°C)_
- GPU under load: _(typical Y°C, should stay <80°C)_
- Case fan layout: _(number + placement)_
- Dust filter cleaning cadence: every 3 months

## Installed software (snapshot)

- Ubuntu Server 24.04 LTS
- Docker + NVIDIA Container Toolkit
- NVIDIA driver: _(e.g., 550.x series)_
- Tailscale (with SSH)
- Ollama (bare-metal install, not container)
- Open WebUI, ComfyUI, Whisper, Kokoro TTS, Jupyter — all containerized via Coolify

## GPU-specific

### Current models pulled

List from `ollama list`. Update as models come and go.
- `llama3.2:3b`
- `qwen2.5:7b`
- `qwen2.5:14b`
- _(add as pulled)_

### Expected VRAM usage

| Model | VRAM |
|---|---|
| llama3.2:3b | ~2 GB |
| qwen2.5:7b | ~5 GB |
| qwen2.5:14b | ~9 GB |
| gpt-oss:20b | ~13 GB |
| qwen2.5:32b | ~20 GB (needs 3090) |

## Known issues / quirks

_(log as discovered)_

## Upgrade plan

- **Stage current:** RTX 3060 12 GB — fits most 7B/14B models comfortably
- **Stage next:** RTX 3090 24 GB (~€600-800 used) — unlocks 20B+ models, larger context windows, LoRA training
- Trigger: when 14B context window feels cramped or when 20B model becomes unusable

## Related

- [`10-hardware/raccoonnest-main.md`](./raccoonnest-main.md)
- [`60-runbooks/full-setup-ai.md`](../60-runbooks/full-setup-ai.md)
- [`60-runbooks/swap-gpu.md`](../60-runbooks/swap-gpu.md)
- [`60-runbooks/replace-raccoonnest-ai.md`](../60-runbooks/replace-raccoonnest-ai.md)
