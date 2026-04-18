# Runbook: Swap or Upgrade GPU on `raccoonnest-ai-1`

**Last updated:** 2026-04-18
**When:** Upgrading 3060 → 3090 (or replacing a failed card)

## Pre-swap

### 1. Verify PSU will handle new GPU

3090 under load pulls ~350W. Plus CPU, mobo, drives → total system ~450-500W at peak. PSU should be **750W minimum**, 850W recommended.

Check current PSU wattage label. If insufficient, order new PSU first and swap both together.

### 2. Full backup of AI-1 state

- Ollama models are large but re-downloadable (`ollama pull`)
- Notebooks, LoRA outputs, training data in `/mnt/data/{notebooks,lora-outputs,training-data}` — backed up via `raccoonnest-main`'s rsync-over-tailnet already
- Trigger manual backup:
  ```bash
  ssh tim@raccoonnest-main "sudo /root/scripts/backup.sh"
  ```

### 3. Note current config

```bash
ssh tim@raccoonnest-ai-1 "nvidia-smi"
```

Save output for comparison.

## Physical swap

### 1. Stop services + shut down

```bash
ssh tim@raccoonnest-ai-1

# Stop AI services gracefully
docker stop open-webui comfyui whisper kokoro-tts jupyter
sudo systemctl stop ollama

# Shutdown
sudo shutdown -h now
```

Wait for box to power off fully.

### 2. Unplug power

### 3. Physical swap

1. Open case (side panel screws)
2. Remove PCIe power cables from old GPU
3. Unscrew GPU bracket from case
4. Release PCIe latch, pull card out
5. Install new card:
   - Align with PCIe x16 slot, press down firmly until latch clicks
   - Screw bracket into case
   - Connect PCIe power cables (one or two 8-pin, check card)
6. Close case

### 4. Power on

## Driver update (if needed)

NVIDIA drivers are forward-compatible. A 3090 works with the same driver as a 3060 in most cases. If you've been keeping drivers updated (`sudo ubuntu-drivers autoinstall`), you're fine.

If you're upgrading from a much older card:
```bash
sudo apt update
sudo ubuntu-drivers autoinstall
sudo reboot
```

## Verify

```bash
nvidia-smi
# Should show new GPU name + VRAM
```

Check memory:
```bash
nvidia-smi --query-gpu=memory.total --format=csv
# 3090 shows 24576 MiB
```

### Docker access

```bash
docker run --rm --gpus all nvidia/cuda:12.4.0-base-ubuntu22.04 nvidia-smi
```

Container should see the new card.

## Restart services

```bash
sudo systemctl start ollama
docker start open-webui comfyui whisper kokoro-tts jupyter
```

Verify each responds.

## Pull bigger models (if upgrading to 3090)

With 24 GB VRAM, you can run models previously too big:
```bash
ollama pull qwen2.5:32b
ollama pull llama3.1:70b-instruct-q4_K_M   # ~40GB, tight fit
```

Update the canonical model list in `plan/30-services/ollama.md`.

## Update documentation

- `plan/10-hardware/raccoonnest-ai-1.md` — new GPU model, VRAM
- `plan/70-decisions/NNN-gpu-upgrade.md` — why you did it
- CHANGELOG entry

## Troubleshooting

**No display / box won't POST:** GPU might not be seated fully. Re-seat. Check PCIe power cables are firmly in.

**`nvidia-smi` shows old GPU or driver mismatch:** `sudo apt purge 'nvidia-*' && sudo apt autoremove && sudo ubuntu-drivers autoinstall && sudo reboot`.

**PSU alarm / random shutdown under load:** PSU under-spec. Turn off, replace PSU.

**New card runs hot (>85°C):** check case airflow, clean dust filters, add a case fan if needed. Modern 3090 needs good front-to-back airflow.

## Related

- [`full-setup-ai.md`](./full-setup-ai.md)
- [`ai-services-setup.md`](./ai-services-setup.md)
