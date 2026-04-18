# Runbook: OpenCode on Laptop Using Remote Ollama

**Last updated:** 2026-04-18
**Time:** 15 min
**Prerequisites:** `raccoonnest-ai-1` running Ollama, `ollama-api.<primary-domain>` exposed via Cloudflare Tunnel with Access service token

## Purpose

Agentic coding on your laptop using local inference on `raccoonnest-ai-1`. No OpenAI API cost, full privacy.

## Step 1: Install OpenCode on laptop

Per current install instructions at [opencode.ai](https://opencode.ai):
```bash
curl -fsSL https://opencode.ai/install | bash
```

Verify:
```bash
opencode --version
```

## Step 2: Get CF Access service token

In Cloudflare → Zero Trust → Access → Service Auth → Service Tokens:
- Find the `ollama-api-token` (created per [`cloudflare-setup.md`](./cloudflare-setup.md))
- Copy Client ID and Client Secret from Vaultwarden (you saved them earlier)

## Step 3: Configure OpenCode

```bash
mkdir -p ~/.config/opencode
vim ~/.config/opencode/config.json
```

```json
{
  "providers": {
    "ollama": {
      "type": "openai-compatible",
      "base_url": "https://ollama-api.<primary-domain>/v1",
      "headers": {
        "CF-Access-Client-Id": "YOUR_CF_CLIENT_ID",
        "CF-Access-Client-Secret": "YOUR_CF_CLIENT_SECRET"
      }
    }
  },
  "default_model": "ollama:qwen2.5:14b",
  "models": {
    "fast": "ollama:qwen2.5:7b",
    "balanced": "ollama:qwen2.5:14b",
    "capable": "ollama:qwen2.5:32b"
  }
}
```

(Adjust model names to what you've pulled via `ollama pull`.)

## Step 4: Test

```bash
cd some-project/
opencode
# Should connect successfully — you'll see a prompt
```

Try a small task: "write a Python function to reverse a string."

If you get auth errors, verify:
- CF Access service token is valid (not expired)
- Service token is allowed in the Access policy for `ollama-api.<primary-domain>`
- Headers are being sent (OpenCode logs network requests in debug mode)

## Step 5: Model selection per task

Use faster/smaller models for simple tasks, larger for complex:

```bash
opencode --model fast     # 7B — quick tweaks, linting
opencode --model balanced # 14B — default
opencode --model capable  # 32B if you have a 3090 — complex refactors
```

## Step 6: Offline fallback

If `raccoonnest-ai-1` is unreachable (travel, outage), you have options:
1. Use a smaller local model on your laptop directly (if laptop has GPU or CPU is fine)
2. Temporarily use OpenAI API backend

Add a second provider in config for emergencies:
```json
{
  "providers": {
    "ollama": { ... },
    "openai": {
      "type": "openai",
      "api_key": "YOUR_OPENAI_KEY"
    }
  }
}
```

Switch: `opencode --provider openai --model gpt-5`.

## Verification

- [ ] OpenCode connects to `ollama-api.<primary-domain>`
- [ ] Test task generates reasonable output
- [ ] Model selection works
- [ ] Config + CF Access service token in Vaultwarden

## Related

- [`ai-services-setup.md`](./ai-services-setup.md)
- [`cloudflare-setup.md`](./cloudflare-setup.md)
