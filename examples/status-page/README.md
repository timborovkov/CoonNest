# Private status page

A small FastAPI page and `/healthz` endpoint for checking that the status container responds. Use the [monitoring setup](../../plan/60-runbooks/monitoring-setup.md) for host metrics and service health.

From the repository root, deploy on the host you want to label.

```bash
RACCOONNEST_HOST_LABEL=raccoonnest-main docker compose -f examples/status-page/docker-compose.yml up -d --build
curl --fail http://127.0.0.1:3050/healthz
sudo tailscale serve --bg --https=3050 http://127.0.0.1:3050
```

Open the URL printed by Serve from an allowed tailnet device. The container uses a loopback port mapping and runs without host mounts or sockets.
