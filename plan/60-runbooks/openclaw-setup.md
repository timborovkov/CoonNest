# Runbook: OpenClaw Sandboxed Setup

**Last updated:** 2026-04-18
**Time:** 2 hours (plus skill-vetting time)
**Prerequisites:** Coolify, Cloudflare Tunnel, `raccoonnest-ai-1` for Ollama fallback, Telegram account, OpenAI API key

## Philosophy

OpenClaw has significant security implications: shell access, file I/O, script execution. Treat it as **untrusted code running on your network**. Every mitigation below is needed.

Guides to read before starting:
- Official: `docs.openclaw.ai` — installation, channels, skills
- Cisco security analysis: `blogs.cisco.com/ai/personal-ai-agents-like-openclaw-are-a-security-nightmare`
- OpenClaw GitHub: `github.com/openclaw/openclaw`

## Step 1: Prepare sandbox directory

```bash
sudo mkdir -p /mnt/data/openclaw/{config,sandbox,skills-vetted}
sudo chown -R 1000:1000 /mnt/data/openclaw
```

- `config/` — OpenClaw gateway config + memory database
- `sandbox/` — the only host path OpenClaw sessions can touch
- `skills-vetted/` — skills you've manually audited

## Step 2: Docker compose for sandboxed OpenClaw

Create a new resource in Coolify → Docker Compose:

```yaml
services:
  openclaw:
    image: ghcr.io/openclaw/openclaw:latest
    container_name: openclaw
    restart: unless-stopped
    user: "1000:1000"
    read_only: true
    tmpfs:
      - /tmp
      - /home/openclaw/.cache
    volumes:
      - /mnt/data/openclaw/config:/home/openclaw/.openclaw
      - /mnt/data/openclaw/sandbox:/workspace
      - /mnt/data/openclaw/skills-vetted:/home/openclaw/.openclaw/skills:ro
    networks:
      - openclaw-net
    ports:
      - "3030:3030"
    environment:
      - OPENAI_API_KEY=${OPENAI_API_KEY}
      - GATEWAY_TOKEN=${OPENCLAW_GATEWAY_TOKEN}
      - TELEGRAM_BOT_TOKEN=${TELEGRAM_BOT_TOKEN}
    cap_drop:
      - ALL
    cap_add:
      - NET_BIND_SERVICE
    security_opt:
      - no-new-privileges:true
    mem_limit: 2g
    cpus: 2.0
    healthcheck:
      test: ["CMD", "wget", "-q", "-O-", "http://localhost:3030/health"]
      interval: 30s
      timeout: 5s
      retries: 3

networks:
  openclaw-net:
    driver: bridge
    internal: false
```

**Hardening applied:**
- `read_only: true` — filesystem is read-only except tmpfs and explicit volumes
- `cap_drop: ALL` — no Linux capabilities except network binding
- `no-new-privileges` — can't escalate
- `mem_limit`/`cpus` — can't starve other services
- Dedicated network — no access to other Coolify service networks
- Skills mounted read-only from `skills-vetted/`

## Step 3: Egress firewall (optional, recommended)

Restrict what destinations OpenClaw can reach. On `raccoonnest-main`:

```bash
sudo vim /etc/docker/daemon.json
```

If you want fine-grained network policy, use a Docker-aware tool like `firejail` or run a dedicated iptables OUTPUT chain on the `openclaw-net` bridge.

Simpler approach: allow only HTTPS outbound, block everything else:
```bash
# On raccoonnest-main, identify openclaw-net interface:
ip link | grep openclaw

# Add iptables rule blocking local subnet from openclaw bridge:
sudo iptables -I FORWARD -i br-<openclaw-bridge-id> -d 192.168.1.0/24 -j DROP
sudo iptables -I FORWARD -i br-<openclaw-bridge-id> -d 10.0.0.0/8 -j DROP   # Tailscale
```

Persist with `iptables-save` + `netfilter-persistent`.

**Cleaner:** use the container option `internal: true` on the network and add explicit egress only for `api.openai.com`, `api.telegram.org`, `raccoonnest-ai-1:11434`. This is more setup but tighter.

## Step 4: Telegram bot setup

1. Telegram → message **@BotFather** → `/newbot`
2. Name: `RaccoonNest Agent`
3. Username: `raccoonnest_tim_bot` (must be unique, end in `_bot`)
4. Copy the bot token → save to Vaultwarden as `TELEGRAM_BOT_TOKEN`
5. `/setprivacy` → disable group privacy (so bot can see commands in groups if you add it to any)
6. Get **your Telegram user ID**: message `@userinfobot` → copy ID (a number like `123456789`)

## Step 5: OpenClaw config

Create `/mnt/data/openclaw/config/openclaw.json`:

```json
{
  "providers": {
    "primary": {
      "type": "openai",
      "api_key": "${OPENAI_API_KEY}",
      "model": "gpt-5"
    },
    "fallback": {
      "type": "openai-compatible",
      "base_url": "http://raccoonnest-ai-1:11434/v1",
      "api_key": "ollama-not-required",
      "model": "qwen2.5:14b"
    }
  },
  "default_provider": "primary",
  "channels": {
    "telegram": {
      "enabled": true,
      "botToken": "${TELEGRAM_BOT_TOKEN}",
      "allowFrom": ["123456789"],
      "groups": {"*": {"requireMention": true}}
    }
  },
  "agents": {
    "defaults": {
      "sandbox": {
        "mode": "non-main"
      },
      "tools": {
        "allow": [
          "bash", "read", "write", "edit",
          "sessions_list", "sessions_history",
          "sessions_send", "sessions_spawn"
        ],
        "deny": [
          "browser", "canvas", "nodes", "cron",
          "discord", "gateway"
        ]
      }
    }
  },
  "workspace": {
    "root": "/workspace"
  }
}
```

Set environment variables in Coolify's env panel (not hardcoded):
- `OPENAI_API_KEY` (from OpenAI dashboard)
- `OPENCLAW_GATEWAY_TOKEN` (generate: `openssl rand -hex 32`, save to Vaultwarden)
- `TELEGRAM_BOT_TOKEN` (from BotFather)

## Step 6: Cloudflare Tunnel + Access

Add tunnel hostname: `agent.<primary-domain>` → `http://localhost:3030`.
CF Access policy: email `<your-inbox>` only.

## Step 7: First launch

Deploy in Coolify. Watch logs:
```bash
docker logs -f openclaw
```

Should see Telegram connection: "Telegram bot online".

## Step 8: First conversation

Open Telegram → find your bot → `/start`. OpenClaw should respond.

Try:
- "Hello, who are you?"
- "What's my RaccoonNest status?" (won't work yet — no skill installed)
- "What tools do you have?"

## Step 9: Install first skills

**Principle: vet every skill before installing. One at a time.**

### Vetting process for any skill

1. Read the skill's source code (`SKILL.md` + any scripts)
2. Check the skill repo's history — who contributed, how recently, any suspicious commits
3. Run Cisco's Skill Scanner (open source — link from their blog):
   ```bash
   git clone <skill-repo>
   skill-scanner /path/to/skill
   ```
4. If scanner flags issues: don't install, OR fix and install a modified version
5. Copy the skill into `/mnt/data/openclaw/skills-vetted/` (read-only mount)
6. Restart OpenClaw container to pick up
7. Record in `plan/30-services/openclaw-skills.md` (see below)

### Recommended first skills

| Skill | Source | What it does | Vet |
|---|---|---|---|
| `raccoonnest-status` | Write yourself | Curl status pages, report | Low risk (read-only HTTP) |
| `github-readonly` | First-party or simple custom | List issues, read repos using your PAT | Medium risk — PAT scope narrowly |
| `calcom-check` | Custom using Cal.com API | Read calendar availability | Low risk |
| `paperless-search` | Custom using Paperless API | Search receipts | Low risk |

Do NOT install community skills labeled "web browsing" / "shell access" / "email compose" without deep review.

### Skills that run code or commands — sandbox them

Any skill that executes code, shell commands, or arbitrary scripts should route through a dedicated sandbox (e.g. [Daytona](https://www.daytona.io/), [E2B](https://e2b.dev/), a Firecracker-based runner, or equivalent) rather than the host shell. Review every skill's blast radius before enabling it — the agent inherits whatever access each skill gives it. Treat "shell access" and "script execution" skills as ammunition, not default features: add them deliberately, aim them at a sandbox, and log what they do. When you eventually pick a sandbox, write an ADR and a `daytona-setup.md` (or equivalent) runbook; for now this is a note to keep you from installing the wrong thing.

## Step 10: Skills documentation

Create `plan/30-services/openclaw-skills.md`:

```markdown
# OpenClaw Skills Inventory

Every skill installed on this OpenClaw instance, with provenance and last-vetted date.

## Installed

### raccoonnest-status (custom, v1)
- Source: `raccoonnest/openclaw-skills/raccoonnest-status/` (this repo)
- Last vetted: 2026-XX-XX
- Capabilities: HTTP GET to status endpoints on `*.<primary-domain>`
- Secrets used: none
- Risk: low

### github-readonly (custom, v1)
- Source: `raccoonnest/openclaw-skills/github-readonly/` (this repo)
- Last vetted: 2026-XX-XX
- Capabilities: GitHub API calls (read only: issues, repo metadata)
- Secrets used: `GITHUB_PAT_READONLY` (scope: `repo:read`)
- Risk: medium — token has read access; can't push/delete

### calcom-check (custom, v1)
- Source: `raccoonnest/openclaw-skills/calcom-check/`
- Last vetted: 2026-XX-XX
- Capabilities: HTTP GET to Cal.com API
- Secrets used: `CALCOM_API_KEY` (read-only scope)
- Risk: low
```

## Step 11: Ongoing

- Watchtower auto-updates OpenClaw image (critical for CVE patches)
- Weekly: Trivy scans the container (per monitoring setup)
- Monthly: review skills, check for updates to vetted ones
- Quarterly: rotate `OPENCLAW_GATEWAY_TOKEN` and `TELEGRAM_BOT_TOKEN`

## Verification

- [ ] `agent.<primary-domain>` loads behind CF Access
- [ ] Telegram bot responds to you
- [ ] Telegram bot ignores messages from any other user ID
- [ ] Container running with all hardening flags (`docker inspect openclaw | grep -E 'ReadonlyRootfs|SecurityOpt|CapDrop'`)
- [ ] At least one custom skill installed and working
- [ ] `/mnt/data/openclaw` in `app-data` restic tag
- [ ] `openclaw-skills.md` created and committed

## Escalation: third-box isolation

If Docker sandbox proves insufficient (you add a skill that breaks out, or risk tolerance demands stronger isolation), the fallback is a dedicated box `raccoonnest-agent`:

1. Buy another small mini PC (same hardware class as `raccoonnest-main`, ~€100-180)
2. Install Ubuntu with LUKS, Docker, Tailscale
3. Add to Coolify as a third server
4. Move OpenClaw there — completely separate OS kernel from your primary infra
5. Same Docker hardening still applies

See shopping list P3. This is a P3 escalation, not a default.

## Troubleshooting

**Bot doesn't respond:** check `docker logs openclaw` for Telegram connection errors. Verify bot token. Verify user ID is in `allowFrom`.

**"Permission denied" inside sandbox:** expected — container is read-only except `/workspace` and tmpfs. Skills must write only there.

**High OpenAI API spend:** OpenClaw can loop. Set OpenAI usage limits in OpenAI dashboard. Consider falling back to Ollama for cheap tasks.

**Auto-update broke something:** pin a specific image version in compose: `ghcr.io/openclaw/openclaw:v2026.X.X` instead of `:latest`. Upgrade manually after testing.

## Related

- [`ai-services-setup.md`](./ai-services-setup.md) — Ollama fallback
- [`cloudflare-setup.md`](./cloudflare-setup.md) — CF Access
- [`monitoring-setup.md`](./monitoring-setup.md) — Trivy + vnstat detection
