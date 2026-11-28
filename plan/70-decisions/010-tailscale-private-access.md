# ADR 010: Private access through Tailscale

**Status:** Accepted for the build plan

**Supersedes:** [ADR 003](003-business-internet-and-static-ip.md) for homelab connectivity

Raccoon Nest needs remote admin access and native clients for the vault, Git and Minecraft. Tailscale grants cover HTTP and TCP on the same private network. Standard OpenSSH also gives local recovery and unattended Coolify and backup jobs a consistent key-based login.

Use Tailscale Serve for private web TLS and keep Cloudflare Tunnel for intentional public web traffic. Close router forwards. Use a separate, narrowly scoped grant for each guest service.

Owner and guest devices need Tailscale for private services. Public webhooks cannot call private Coolify. Deploy from a tailnet-connected runner or trigger deployments from the dashboard. The LAN and console remain available for local recovery.
