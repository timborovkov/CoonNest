# Build plan

Start with the [architecture](00-architecture.md). Use the setup and recovery runbooks as you bring each host online.

| Reference | Contents |
| --- | --- |
| [Hardware](10-hardware/) | Host roles, storage and expansion |
| [Pre-install setup](20-setup/) | Checklist and BIOS settings |
| [Service ports](30-services/ports.md) | Service endpoints and access |
| [Guest access](35-guest-access/) | Inviting people and revoking access |
| [Network](40-network.md) | Tailnet, public ingress and LAN recovery |
| [Credentials](50-credentials.md) | Inventory and offline recovery |
| [Runbooks](60-runbooks/) | Setup, operations and recovery |
| [Decisions](70-decisions/) | Why the architecture was chosen |
| [Postmortems](80-postmortems/) | Incident notes and template |

Replace placeholders with your values before running commands. In a URL, `<tailnet>.ts.net` is the full DNS suffix from Tailscale's DNS page.
