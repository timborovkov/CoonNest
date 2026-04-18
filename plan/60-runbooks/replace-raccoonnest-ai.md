# Runbook: Replace `raccoonnest-ai-1` (Total Loss)

**Last updated:** 2026-04-18
**Scenario:** GPU desktop gone, hardware failure, or swapping chassis

## Good news

`raccoonnest-ai-1` holds less irreplaceable state than main. Most of what it has:
- **Re-downloadable:** Ollama models, container images, HuggingFace cache
- **Backed up elsewhere:** notebooks, LoRA outputs, training-data mirrored to `raccoonnest-main:/mnt/data/ai-mirror/` nightly

So recovery is faster than `raccoonnest-main`. Typical: 1-2 hours.

## Step 1: Replacement hardware

Per P2 shopping list:
- Dell Precision 3640 / 5820 / T3620 / T3630
- HP Z2 G4/G5/G8
- Lenovo ThinkStation P330/P340
- i5/i7 9th gen+, 32+ GB RAM, 750W+ PSU, 2× PCIe x16

Get used on Okidoki.ee (€150-300 for the chassis). Install GPU (existing or new) and NVMe.

## Step 2: Rehydrate via Recovery USB

Follow [`recovery-usb-use.md`](./recovery-usb-use.md). Pick **`ai-1`** at the `bootstrap.sh` prompt.

`bootstrap-ai.sh` handles:
- Base packages + hardening
- Tailscale join
- NVIDIA drivers + Container Toolkit
- Ollama install (bare-metal)
- Docker

Does NOT run a B2 restic restore — because AI-1 data is mirrored to `raccoonnest-main` and backed up from there.

## Step 3: Restore mirrored data

On `raccoonnest-main`:

```bash
# Copy mirrored ai-1 data back to fresh ai-1
rsync -avz /mnt/data/ai-mirror/notebooks/     tim@raccoonnest-ai-1:/mnt/data/notebooks/
rsync -avz /mnt/data/ai-mirror/lora-outputs/  tim@raccoonnest-ai-1:/mnt/data/lora-outputs/
rsync -avz /mnt/data/ai-mirror/training-data/ tim@raccoonnest-ai-1:/mnt/data/training-data/
```

## Step 4: Re-pull models

On fresh `raccoonnest-ai-1`:
```bash
# Match your standard model list from plan/30-services/ollama.md
ollama pull llama3.2:3b
ollama pull qwen2.5:7b
ollama pull qwen2.5:14b
ollama pull gpt-oss:20b
# Any custom/fine-tuned models you had: re-upload from laptop
```

Takes 20-60 min depending on bandwidth.

## Step 5: Redeploy AI services via Coolify

From `coolify.<primary-domain>`:
- Server `raccoonnest-ai-1` should show online (via Tailscale)
- If it shows offline: remove + re-add per [`add-coolify-server.md`](./add-coolify-server.md)
- For each AI app (Open WebUI, ComfyUI, Whisper, Kokoro, Jupyter): Redeploy

## Step 6: Recreate container bind mounts

Confirm all volumes map to `/mnt/data/{comfyui,whisper-cache,kokoro-cache,open-webui,notebooks}` and that those paths exist on fresh ai-1.

If a service has config that was lost (e.g., ComfyUI custom nodes, Jupyter installed packages): re-install. These are lightweight.

## Step 7: Update cloudflared routes

`raccoonnest-main`'s cloudflared tunnel forwards to `raccoonnest-ai-1` for AI subdomains. Since `raccoonnest-ai-1` has same tailnet hostname, no config change needed — tailnet address is stable.

Verify:
```bash
curl -I https://ollama-chat.<primary-domain>  # should 200 or redirect to CF Access
```

## Step 8: Rotate AI-related secrets

- [ ] Open WebUI admin password
- [ ] Jupyter token
- [ ] Bearer token for Ollama API (update `ollama-api.<primary-domain>` service token in Cloudflare)
- [ ] SSH key for `raccoonnest-main → raccoonnest-ai-1` rsync (old key might be on old disk)

## Step 9: Verify

- [ ] `nvidia-smi` works on fresh ai-1
- [ ] `ollama list` shows pulled models
- [ ] `ollama-chat.<primary-domain>` responds
- [ ] ComfyUI renders test image
- [ ] Jupyter accessible, `!nvidia-smi` works in a cell
- [ ] `raccoonnest-ai-1.<primary-domain>` status page works
- [ ] Backup script on main successfully rsyncs from new ai-1
- [ ] OpenCode on laptop still connects to `ollama-api.<primary-domain>`

## Step 10: Postmortem + CHANGELOG

Same as main replacement. Document what happened, duration, issues, rotations.

## Adding a "raccoonnest-ai-2" instead of replacement

If you're not replacing but adding a second AI box (say, kept the 3060 and got a 3090 separately):
1. Buy second chassis + assemble
2. Use Recovery USB · AI, at prompt enter `ai-2` (not `ai-1`)
3. Add `raccoonnest-ai-2` config block to `raccoonnest-config.json`
4. `bootstrap-ai.sh` uses `ai-2` as the suffix for hostname and paths
5. Add as Coolify server (per [`add-coolify-server.md`](./add-coolify-server.md))
6. Distribute AI workloads between ai-1 and ai-2 as desired

## Related

- [`recovery-usb-use.md`](./recovery-usb-use.md)
- [`full-setup-ai.md`](./full-setup-ai.md)
- [`ai-services-setup.md`](./ai-services-setup.md)
- [`add-coolify-server.md`](./add-coolify-server.md)
