# CoonNest Status Page

A small FastAPI app that serves a public status page for each box.

- `coonnest-main.<primary-domain>` → this app running on `coonnest-main:3050`
- `coonnest-ai-1.<primary-domain>` → this app running on `coonnest-ai-1:3050`

## What it shows

- Raccoon ASCII + CoonNest title
- Box hostname and location
- Uptime, CPU%, RAM%, disk% for `/mnt/data`
- Tailscale online indicator
- Link to the public repo

## What it deliberately doesn't show

- Internal IP addresses
- Software versions
- Service URLs or container names
- Log content
- Anything that would help an attacker fingerprint the box

## Deploy via Coolify

1. Coolify → New Resource → Docker Compose (or Dockerfile)
2. Paste `docker-compose.yml` contents
3. Set `COONNEST_LOCATION` env var if needed
4. Destination: the box you want status for (deploy one per box)
5. Attach to Cloudflare Tunnel hostname `coonnest-<box>.<primary-domain>` → `http://localhost:3050`

## Environment variables

| Var | Default | Purpose |
|---|---|---|
| `COONNEST_LOCATION` | `your city, CC` | Displayed in UI |
| `COONNEST_DATA_PATH` | `/mnt/data` | Disk % is reported for this mount |
| `COONNEST_REPO_URL` | `https://github.com/timborovkov/CoonNest` | Footer link |
| `COONNEST_ASCII_DIR` | `/app/ascii` | Where to find raccoon.txt + title.txt |

## Dev

```bash
pip install -r requirements.txt
export COONNEST_ASCII_DIR=../ascii
uvicorn main:app --reload --port 3050
```

## Health check

`GET /healthz` returns `{"status": "ok"}`.

Use this in Uptime Kuma as a higher-signal check than just the main page.
