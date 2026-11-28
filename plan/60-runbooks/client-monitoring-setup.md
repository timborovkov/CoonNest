# Share service status with a client

Use Uptime Kuma to monitor client sites, APIs and certificates. Set up one monitor group per client and agree on which failures should notify them.

Keep the main monitoring instance private. For a client with tailnet access, use a separately scoped status service and grant only its port. If a client needs a public page, publish a separate status page containing only the agreed service names and health information. Avoid giving a public tunnel hostname to the main monitoring origin.

Trigger a test incident and confirm the page and alerts match what the client expects. Remove the credential, grant or public route when the engagement ends.
