# Run Minecraft on demand

Deploy the [Crafty example](../../examples/compose-templates/crafty.yml) on the main host. Keep the admin UI private and start the Minecraft Java server when people are playing.

1. Create the persistent directories in the example and deploy it. Crafty's local admin origin uses HTTPS on port 8123. Check that Crafty presents the certificate you expect on loopback, then create the private listeners.

   ```bash
   sudo tailscale serve --bg --https=8123 https+insecure://127.0.0.1:8123
   sudo tailscale serve --bg --tcp=25565 tcp://127.0.0.1:25565
   ```

2. Sign in at `https://raccoonnest-main.<tailnet>.ts.net:8123`. Change the initial admin credentials and add a Java server on port 25565.
3. Enable online authentication and the Minecraft allowlist. [Grant players](../35-guest-access/) TCP 25565 only. Players connect to `raccoonnest-main.<tailnet>.ts.net:25565` while signed in to Tailscale.
4. Verify a player can join and cannot open Crafty. The game should be unreachable from a device without tailnet access.
5. Stop the server from Crafty after play. Stop the Crafty container too if you rarely need it, and include its world and configuration volumes in backups.
