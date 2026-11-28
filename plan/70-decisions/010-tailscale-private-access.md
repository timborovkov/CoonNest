# ADR 010: Private access through Tailscale

**Status:** Accepted for the build plan

**Supersedes:** [ADR 003](003-business-internet-and-static-ip.md) for homelab connectivity

Raccoon Nest needs remote admin access and native clients for the vault, Git and Minecraft. Tailscale grants cover HTTP and TCP on the same private network. Standard OpenSSH also gives local recovery and unattended Coolify and backup jobs a consistent key-based login.

Use Tailscale Serve to reach Coolify’s private HTTPS proxy and Cloudflare Tunnel for the main host’s public web namespace. Coolify generates each web app route from its domain. A separate loopback listener restricts the tunnel to public hostnames. Close router forwards. Use a separate, narrowly scoped grant for each guest service.

Owner and guest devices need Tailscale for private services. Public webhooks cannot call private Coolify. Deploy from a tailnet-connected runner or trigger deployments from the dashboard. The LAN and console remain available for local recovery.
