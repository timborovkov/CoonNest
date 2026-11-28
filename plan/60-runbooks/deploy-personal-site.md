# Runbook: Deploy Personal Website (Next.js) to `<primary-domain>`

**Last updated:** 2026-04-18
**Time:** 30 min setup, 5 min per subsequent deploy
**Prerequisites:** Coolify + Cloudflare Tunnel configured, Next.js repo on GitHub

## Pattern

GitHub Actions builds image → pushes to GHCR → Coolify pulls and deploys. Zero build load on `raccoonnest-main`.

## Step 1: Dockerize the Next.js app (in your site repo)

`Dockerfile` in repo root:

```dockerfile
FROM node:20-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json* ./
RUN npm ci

FROM node:20-alpine AS builder
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY . .
ENV NEXT_TELEMETRY_DISABLED 1
RUN npm run build

FROM node:20-alpine AS runner
WORKDIR /app
ENV NODE_ENV production
ENV NEXT_TELEMETRY_DISABLED 1
RUN addgroup --system --gid 1001 nodejs && adduser --system --uid 1001 nextjs
COPY --from=builder /app/public ./public
COPY --from=builder --chown=nextjs:nodejs /app/.next/standalone ./
COPY --from=builder --chown=nextjs:nodejs /app/.next/static ./.next/static
USER nextjs
EXPOSE 3000
ENV PORT 3000
ENV HOSTNAME "0.0.0.0"
CMD ["node", "server.js"]
```

In `next.config.js`:
```js
module.exports = {
  output: 'standalone',
}
```

## Step 2: GitHub Actions → GHCR

`.github/workflows/docker.yml`:

```yaml
name: Build and push image
on:
  push:
    branches: [main]
  workflow_dispatch:

jobs:
  build:
    runs-on: ubuntu-latest
    permissions:
      contents: read
      packages: write
    steps:
      - uses: actions/checkout@v4
      - uses: docker/setup-buildx-action@v3
      - uses: docker/login-action@v3
        with:
          registry: ghcr.io
          username: ${{ github.actor }}
          password: ${{ secrets.GITHUB_TOKEN }}
      - uses: docker/metadata-action@v5
        id: meta
        with:
          images: ghcr.io/timborovkov/${{ github.event.repository.name }}
          tags: |
            type=ref,event=branch
            type=sha,format=short
            type=raw,value=latest,enable={{is_default_branch}}
      - uses: docker/build-push-action@v5
        with:
          context: .
          push: true
          tags: ${{ steps.meta.outputs.tags }}
          labels: ${{ steps.meta.outputs.labels }}
          cache-from: type=gha
          cache-to: type=gha,mode=max
```

Make package public in GitHub: repo → Packages → select the package → Package settings → Change visibility → Public. Lets Coolify pull without auth.

## Step 3: Coolify deploy

Coolify → Projects → `web-presence` → New Resource → **Public Repository** → Docker Image:
- Image: `ghcr.io/timborovkov/timb-dev-site:latest`
- Port: 3000 in container, **3010** on host
- Destination: `raccoonnest-main`
- Environment variables: whatever your Next.js app needs (NEXT_PUBLIC_*, API keys if any — set via Coolify UI, not Dockerfile)
- Deploy

## Step 4: Cloudflare Tunnel hostname

Already added in `cloudflare-setup.md`: `<primary-domain>` → `http://localhost:3010`.

Verify: `curl -I https://<primary-domain>` returns 200.

## Step 5: Auto-redeploy on new image

Coolify → the app → Settings → **Watchtower / Auto-pull**: enabled, check every 5 min.

Now: `git push main` → GitHub Actions builds + pushes `latest` tag → Coolify detects new digest → pulls + restarts container.

## Step 6: Deploy workflow

```
local edit → git push → GHA builds (~3 min) → Coolify pulls (~30s) → live
```

## Step 7: Rollback

If a bad deploy ships:

```bash
# On raccoonnest-main:
docker ps --format '{{.ID}} {{.Image}}' | grep timb-dev-site
# Note the current image digest

# Roll back to previous SHA:
# Find the commit SHA of the last-good version
# Coolify → app → Deployments → find older deployment → click "Redeploy"
# OR manually pull and run:
docker pull ghcr.io/timborovkov/timb-dev-site:sha-abc123
# Update Coolify app image tag to that SHA, redeploy
```

Coolify keeps last 5 deployments — easy one-click rollback from the UI.

## Verification

- [ ] Pushing to main triggers GHA build that succeeds
- [ ] Image appears under `ghcr.io/timborovkov/timb-dev-site`
- [ ] Coolify shows container running, healthy
- [ ] `https://<primary-domain>` serves the site
- [ ] New push → auto-redeploy works end-to-end

Keep the site origin published on `127.0.0.1:3010` for the host tunnel connector. Trigger deployments in Coolify or from a trusted runner on the tailnet.

## Related

- [Builds off-platform](../70-decisions/005-builds-off-platform.md) — when to use GHCR vs other patterns
- [`add-new-service.md`](./add-new-service.md) — generic new-app pattern
