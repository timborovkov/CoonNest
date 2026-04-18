# RaccoonNest Status Page

A small FastAPI app that serves a public status page for each box.

- `raccoonnest-main.<primary-domain>` → this app running on `raccoonnest-main:3050`
- `raccoonnest-ai-1.<primary-domain>` → this app running on `raccoonnest-ai-1:3050`

## What it shows

- Raccoon ASCII + RaccoonNest title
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
3. Set `RACCOONNEST_LOCATION` env var if needed
4. Destination: the box you want status for (deploy one per box)
5. Attach to Cloudflare Tunnel hostname `raccoonnest-<box>.<primary-domain>` → `http://localhost:3050`

## Environment variables

| Var | Default | Purpose |
|---|---|---|
| `RACCOONNEST_LOCATION` | `your city, CC` | Displayed in UI |
| `RACCOONNEST_DATA_PATH` | `/mnt/data` | Disk % is reported for this mount |
| `RACCOONNEST_REPO_URL` | `https://github.com/timborovkov/raccoon-nest` | Footer link |
| `RACCOONNEST_ASCII_DIR` | `/app/ascii` | Where to find raccoon.txt + title.txt |

## Dev

```bash
pip install -r requirements.txt
export RACCOONNEST_ASCII_DIR=../ascii
uvicorn main:app --reload --port 3050
```

## Health check

`GET /healthz` returns `{"status": "ok"}`.

Use this in Uptime Kuma as a higher-signal check than just the main page.
