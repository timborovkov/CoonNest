# Set up automatic web app routes in Coolify

Set this up once per host. Afterward, the hostname you enter in Coolify determines whether a web app is private or public. Use a Cloudflare-hosted DNS zone. The examples use `example.com`; replace it with your zone. Review existing DNS and tunnel routes before reserving the wildcard. The zone apex and single-level subdomains are the public namespace. Reserve `home.example.com` for private names.

| Coolify destination | Domain example | Entry point |
| --- | --- | --- |
| Main, private | `https://photos.home.example.com:2283` | Tailscale |
| AI, private | `https://chat.ai.home.example.com:8080` | Tailscale |
| Main, public | `https://booking.example.com:3000` | Cloudflare Tunnel |

The port in the Coolify domain field is the **container port**. Visitors use the HTTPS hostname without that port. Coolify creates and updates the app router from the domain. [Coolify domains](https://coolify.io/docs/core/networking/domains)

## Prepare DNS

Create these records once with `cf dns records create` or update existing records with the corresponding edit operation. Check the active zone and authentication profile first.

| Name | Type | Value | Proxy |
| --- | --- | --- | --- |
| `*.home.example.com` | A | Main's `tailscale ip -4` | DNS only |
| `*.ai.home.example.com` | A | AI's `tailscale ip -4` | DNS only |
| `*.example.com` | CNAME | `<tunnel-id>.cfargotunnel.com` | Proxied |

For example, create the main private wildcard after setting `NEST_ZONE` to your DNS zone and `NEST_MAIN_IP` to main's Tailscale IPv4:

```bash
dns_body="$(jq -nc --arg name "*.home.$NEST_ZONE" --arg ip "$NEST_MAIN_IP" \
  '{type: "A", name: $name, content: $ip, proxied: false, ttl: 1}')"
cf dns records create --zone "$NEST_ZONE" --body "$dns_body" --dry-run
```

Review the request before repeating it without `--dry-run`. Create the AI wildcard when that host is enrolled.

Create a proxied apex CNAME to the same tunnel if you serve your site at the apex. Existing exact DNS records take precedence over wildcard records at those names. Cloudflare Universal SSL covers the apex and single-level public subdomains. Private TLS comes from Traefik. The private wildcard records resolve to tailnet addresses even outside the tailnet. A resolver with DNS rebinding protection can block these answers. Use a [restricted Tailscale nameserver](https://tailscale.com/docs/reference/faq/dns-rebinding) for the private suffix if needed.

## Configure the integrated Traefik proxy

Keep Traefik v3 selected under **Servers → Proxy**. Edit the Compose config under **Proxy → Configuration** on each host. Keep the existing Docker and file providers and the `http` and `https` entry points inside the container. Replace the published port list with the following. Add the second mapping on main only.

```yaml
ports:
  - "127.0.0.1:8443:443"
  - "127.0.0.1:8081:8081" # Main only
```

Set `http` and `https` as the default entry points. Add `publicapps` on main only. It receives only routers explicitly assigned to it. Keep the existing `https` listener on internal port 443.

```text
--entrypoints.http.asdefault=true
--entrypoints.https.asdefault=true
--entrypoints.publicapps.address=:8081
```

Use the [Coolify DNS challenge procedure](https://coolify.io/docs/core/networking/proxy/traefik/dns-challenge). Remove the existing `httpchallenge` flags and keep the `letsencrypt` resolver name and ACME storage. Add `--certificatesresolvers.letsencrypt.acme.dnschallenge.provider=cloudflare`. Mount a root-readable token file from the host as read-only and set `CF_DNS_API_TOKEN_FILE` to its container path. Scope the token to the relevant zone with Zone Read and DNS Edit permissions. Keep the file and the ACME store in your protected recovery material. [Lego Cloudflare provider](https://go-acme.github.io/lego/dns/cloudflare/)

Under **Proxy → Dynamic Configurations** add [main.dynamic.yml](../../examples/coolify-ingress/main.dynamic.yml) on main and [ai.dynamic.yml](../../examples/coolify-ingress/ai.dynamic.yml) on AI. Replace the example zone in hostnames, certificate domains, TLS server name and escaped regular expressions. Restart each proxy and verify wildcard issuance in its logs before switching traffic. The main host's public listener accepts the apex and single-level public names. It passes the original host to Coolify over verified loopback TLS. The AI host has no public listener.

On each host, give the owner access to TCP 443 using the [tailnet policy example](../../examples/tailnet-policy.example.json), then run:

```bash
sudo tailscale serve --bg --tcp=443 tcp://127.0.0.1:8443
```

In **Servers → General**, set the host's **Wildcard Domain** to `https://home.example.com` on main and `https://ai.home.example.com` on AI so generated app names default to private. TCP 443 grants access to all private web apps on the target host. Keep app logins enabled. For guests who need only one service, use a dedicated host or a separate listener with a narrow grant.

## Connect Cloudflare once

Point the public wildcard tunnel route to `http://127.0.0.1:8081` on main using the [tunnel example](../../examples/coolify-ingress/tunnel-ingress.example.json) and the [Cloudflare runbook](cloudflare-setup.md#tunnel). Preserve the request's original Host. Enable HTTPS at the Cloudflare edge. Keep the tunnel directed at port 8081 and the router forwards closed.

## Deploy and check

1. Deploy two temporary web apps on main, one private and one public, with different response bodies. Enter their domains in Coolify and deploy with the integrated proxy and Coolify-managed labels. Leave host port mappings empty.
2. From an owner device, confirm the private app loads over HTTPS. From an off-tailnet device, confirm the public app loads over HTTPS and the private hostname is unreachable. From the main host, run `curl -i -H 'Host: test.home.example.com' http://127.0.0.1:8081/` and expect a 404.
3. Change the public app's domain in Coolify, redeploy and check the new hostname without editing DNS or the tunnel. Verify the old hostname no longer serves the app. Remove both test apps.

For recovery, restore the proxy files, scoped DNS token and ACME store. Recreate the one Serve forwarder per host and update the private wildcard A record if the host's Tailscale IP changed.
