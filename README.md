# Raccoon Nest

Raccoon Nest is my home lab for running personal services and local AI. A mini PC handles storage, backups and apps. A separate GPU workstation runs models and notebooks when I need them.

Tailscale connects my devices to both machines. SSH, photos, documents, the password vault, Git and AI tools are private by default. Cloudflare Tunnel is for pages people need to reach without joining my network, such as my site and booking page.

This repo contains the [build plan](plan/) and [example configs](examples/). The examples still need end-to-end testing on the servers.

| Start here | What you'll find |
| --- | --- |
| [Architecture](plan/00-architecture.md) | The two hosts, service priorities and rollout order |
| [Network](plan/40-network.md) | Tailscale access, public routes and firewall rules |
| [Service ports](plan/30-services/ports.md) | Endpoints and access by service |
| [Runbooks](plan/60-runbooks/) | Setup, backups, recovery and maintenance |

[Tim Borovkov](https://timb.dev) · [MIT license](LICENSE)
