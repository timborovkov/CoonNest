# Runbook: AI Services Setup

**Last updated:** 2026-04-18
**Time:** 2 hours
**Prerequisites:** `raccoonnest-ai-1` fully set up per [`full-setup-ai.md`](./full-setup-ai.md), added as Coolify server per [`add-coolify-server.md`](./add-coolify-server.md)

## Services

| Service | Port | Subdomain | Access | Always-on? |
|---|---|---|---|---|
| Ollama | 11434 | `ollama-api.<primary-domain>` | Bearer + CF Access service token | yes (bare metal) |
| Open WebUI | 3001 | `ollama-chat.<primary-domain>` | CF Access user auth | yes |
| LibreChat | 3081 | `librechat.<primary-domain>` | CF Access user auth | yes (or on-demand) |
| ComfyUI | 8188 | `comfyui.<primary-domain>` | CF Access user auth | **on-demand** |
| Whisper | 9000 | `whisper.raccoonnest-ai-1.<tailnet>` | Tailnet-only | yes |
| Kokoro TTS | 8880 | `tts.raccoonnest-ai-1.<tailnet>` | Tailnet-only | yes |
| Jupyter | 8888 | `jupyter.<primary-domain>` | CF Access + Jupyter token | **on-demand** |

**Two chat UIs side-by-side, intentional:**
- **Open WebUI** — simple, fast, your daily driver for "ask the local model a question"
- **LibreChat** — power UI when you need tools (function calling), multiple providers in one chat, assistants, plugins

Both point at the same Ollama instance. They don't conflict.

For on-demand services (ComfyUI, Jupyter), see [`on-demand-services.md`](./on-demand-services.md). They're stopped by default; start with `svc.sh start comfyui` when needed.

## Ollama (already installed per `full-setup-ai.md`)

Expose via Cloudflare Tunnel for API access from laptop / OpenCode:

In Cloudflare tunnel config on `raccoonnest-main`, add hostname:
- `ollama-api.<primary-domain>` → `http://raccoonnest-ai-1:11434`

CF Access policy:
- Service token (for automated API calls from OpenCode, etc.)
- Bearer token check: Ollama doesn't natively support auth, so add a minimal auth proxy OR rely on CF Access service token alone

**Simpler recommended:** rely on Cloudflare Access service token for authentication. Clients must send `CF-Access-Client-Id` and `CF-Access-Client-Secret` headers. See [`opencode-setup.md`](./opencode-setup.md) for client config.

## Open WebUI

Compose sketch: [`../../examples/compose-templates/open-webui.yml`](../../examples/compose-templates/open-webui.yml)

Deploy via Coolify on `raccoonnest-ai-1`:

```yaml
services:
  open-webui:
    image: ghcr.io/open-webui/open-webui:main
    container_name: open-webui
    restart: unless-stopped
    ports: ["3001:8080"]
    environment:
      - OLLAMA_BASE_URL=http://host.docker.internal:11434
      - WEBUI_AUTH=true
      - WEBUI_NAME=RaccoonNest AI
      - ENABLE_SIGNUP=false
      - DEFAULT_USER_ROLE=user
    extra_hosts:
      - "host.docker.internal:host-gateway"
    volumes:
      - /mnt/data/open-webui:/app/backend/data
```

Cloudflare Tunnel hostname: `ollama-chat.<primary-domain>` → `http://raccoonnest-ai-1:3001` with CF Access (your real inbox).

First access: create admin account → save to Vaultwarden. Disable signup in admin settings.

## LibreChat

Compose sketch: [`../../examples/compose-templates/librechat.yml`](../../examples/compose-templates/librechat.yml)

Deploy via Coolify on `raccoonnest-ai-1`. The compose template includes the required MongoDB and Meilisearch sidecars.

**Required env vars** (generate each, save to Vaultwarden, paste into Coolify):
```bash
openssl rand -hex 32   # LIBRECHAT_JWT_SECRET
openssl rand -hex 32   # LIBRECHAT_JWT_REFRESH_SECRET
openssl rand -hex 32   # LIBRECHAT_CREDS_KEY
openssl rand -hex 16   # LIBRECHAT_CREDS_IV (must be 16 bytes / 32 hex chars)
openssl rand -hex 32   # LIBRECHAT_MEILI_MASTER_KEY
```

Plus `OPENAI_API_KEY` if you want OpenAI as an alternative endpoint.

**Configure Ollama as custom endpoint:** create `/mnt/data/librechat/config/librechat.yaml`:

```yaml
version: 1.2.4
cache: true
endpoints:
  custom:
    - name: "Ollama"
      apiKey: "ollama"
      baseURL: "http://host.docker.internal:11434/v1/"
      models:
        default: ["llama3.2:3b", "qwen2.5:7b", "qwen2.5:14b"]
        fetch: true
      titleConvo: true
      titleModel: "llama3.2:3b"
      modelDisplayLabel: "Ollama"
```

Restart the container after creating the config file. See [LibreChat docs on Ollama integration](https://www.librechat.ai/docs/configuration/librechat_yaml/ai_endpoints/ollama) for full options (multimodal, embedding endpoints, etc.).

Cloudflare Tunnel hostname: `librechat.<primary-domain>` → `http://raccoonnest-ai-1:3081` with CF Access.

First access: register first user (becomes admin), then disable registration in env vars (`ALLOW_REGISTRATION=false` already set in template) and redeploy.


## ComfyUI

```yaml
services:
  comfyui:
    image: yanwk/comfyui-boot:latest
    container_name: comfyui
    restart: unless-stopped
    runtime: nvidia
    ports: ["8188:8188"]
    volumes:
      - /mnt/data/comfyui:/root/ComfyUI
    environment:
      - NVIDIA_VISIBLE_DEVICES=all
```

Pull initial models into `/mnt/data/comfyui/models/checkpoints/` (SDXL, Flux, etc.).

Cloudflare Tunnel hostname: `comfyui.<primary-domain>` → `http://raccoonnest-ai-1:8188` with CF Access.

## Whisper (STT)

```yaml
services:
  whisper:
    image: onerahmet/openai-whisper-asr-webservice:latest-gpu
    container_name: whisper
    restart: unless-stopped
    runtime: nvidia
    ports: ["9000:9000"]
    environment:
      - ASR_MODEL=large-v3
      - ASR_ENGINE=faster_whisper
      - NVIDIA_VISIBLE_DEVICES=all
    volumes:
      - /mnt/data/whisper-cache:/root/.cache
```

Tailnet-only — no Cloudflare tunnel. Access via `http://raccoonnest-ai-1:9000` from your laptop when on tailnet.

Test:
```bash
curl -F "audio_file=@test.mp3" http://raccoonnest-ai-1:9000/asr?task=transcribe&language=en
```

## Kokoro TTS

```yaml
services:
  kokoro-tts:
    image: ghcr.io/remsky/kokoro-fastapi-gpu:latest
    container_name: kokoro-tts
    restart: unless-stopped
    runtime: nvidia
    ports: ["8880:8880"]
    environment:
      - NVIDIA_VISIBLE_DEVICES=all
    volumes:
      - /mnt/data/kokoro-cache:/root/.cache
```

Tailnet-only. API at `http://raccoonnest-ai-1:8880/v1/audio/speech` (OpenAI-compatible).

## Jupyter

```yaml
services:
  jupyter:
    image: quay.io/jupyter/pytorch-notebook:cuda12-latest
    container_name: jupyter
    restart: unless-stopped
    runtime: nvidia
    ports: ["8888:8888"]
    environment:
      - NVIDIA_VISIBLE_DEVICES=all
      - JUPYTER_TOKEN=<strong random token — save to Vaultwarden>
    volumes:
      - /mnt/data/notebooks:/home/jovyan/work
      - /mnt/data/training-data:/home/jovyan/data
      - /mnt/data/lora-outputs:/home/jovyan/outputs
    user: root
    command: start-notebook.sh --NotebookApp.token='${JUPYTER_TOKEN}' --NotebookApp.allow_root=True
```

Cloudflare Tunnel: `jupyter.<primary-domain>` → `http://raccoonnest-ai-1:8888` with CF Access **and** Jupyter token in URL: `https://jupyter.<primary-domain>/?token=<token>`.

## Verification

- [ ] `curl http://raccoonnest-ai-1:11434/api/tags` lists models
- [ ] `ollama-chat.<primary-domain>` behind CF Access, chats with Ollama
- [ ] `comfyui.<primary-domain>` renders test image
- [ ] Whisper transcribes test audio
- [ ] Kokoro generates test speech
- [ ] `jupyter.<primary-domain>` loads notebook with GPU available (`!nvidia-smi` in a cell)

## Maintenance

- Watchtower updates containers; pin versions on critical ones
- `ollama list` to inspect disk usage; remove unused models: `ollama rm <model>`
- Monitor GPU temperature (alert set up per `monitoring-setup.md`)

## Related

- [`full-setup-ai.md`](./full-setup-ai.md)
- [`opencode-setup.md`](./opencode-setup.md)
- [`add-coolify-server.md`](./add-coolify-server.md)
