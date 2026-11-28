# Deploy a service in Coolify

1. Choose the destination and create a resource from Git, a container image or a service template. Review the image and configure required secrets and persistent storage.
2. For a web app, [choose a private or public domain](add-new-subdomain.md). Enter the container port in Coolify and leave host port mappings empty. If a service needs a separate TCP listener, reserve its port in the [service registry](../30-services/ports.md).
3. Deploy and test the app’s login and intended access. Check a private app from an owner device and from outside the tailnet.
4. Add persistent state to [backups](backups-setup.md) and set up [monitoring](monitoring-setup.md) as needed. Record the deployed hostname and recovery details.
