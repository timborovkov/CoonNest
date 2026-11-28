```
             %@                                          @%@
           %%%%%%%%                                  @%%%%%%%
          %%%%%%%%%%%@                             %%%%%%%%%%%
          %%%#:.*%%%%%%@   %%%%%%%%%%%%%%%%%@    %%%%%%#-.+%%%@
          %%%+    +%%%%%%#+-....        ....:=*%%%%%%#.   -%%%%
          %%%+     .#%%%*.                     =%%%%-     =%%%%
          %%%#.      =%#=                      :#%*.      +%%%
          %%%%-                                          .%%%%
           %%%*                                          =%%%
            %%%=                                        :%%%
             %#-                   ..                   :*%
            @%+.                   :-                    -%%
           @%+.                    :=                     =%@
  %%%@%%%%%#-     .::              +#.             .::     :*%%%%%@%%%
  %#.:-==:.     .#%%%%%%%=  =     :%%-     =  -%%%%%%%%-      :-==:.+%
  %#           :#%%%%%%%%%%%%#    +%%#.   +%#%%%%%%%%%%%=           =%
  %%.        =#%%%%%%%%%%%%%%%%+.-%%%%+.=#%%%%%%%%%%%%%%%%+         *%
  @%+    +#%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%#*.   -#@
 %%%%=   .#%%%%%%%%%%+.-=#%%%%%%%%%##%%%%%%%%%#+-:-%%%%%%%%%%%-   .#%%%
 @%%%%=   .#%%%%%%%%%%#-    :#%%#:    .+%%%-    :*%%%%%%%%%%%-   :#%%%@
  @%#-=:    *%%%%%%%%%%%%*++#%%=        -#%%*+*%%%%%%%%%%%%#:   :=-*%@
   @%#:      -#%%%%%%%%%%%%%%%-          .#%%%%%%%%%%%%%%%+      .+%@
    @%#-       +%%%%%%%%%%%%=+            -+#%%%%%%%%%%%*.      :*%@
      %%*:       =#%%%%%%%%-                .#%%%%%%%%+.      .+%%
       @%%*:.      :#%%%%%%        .:.       #%%%%%%-       .+%%@
          %%#=:.  .=*###%%%      =#-:+#.     *%%%##*=:  ..=#%%
            @%%%#+-...   .#.      *%%#:      #:    ..:=#%%%@
            @%%%%%%#=.    -#                =+.    :*%%%%%%@
                 @%%%%%%%%%%#   .*%%%%#-   *%%%%%%%%%%%
                            %%#%%%%%%%%%%#%%
                                  @%%@@
```

```
    ____                                       _   __          __
   / __ \____ _______________  ____  ____     / | / /__  _____/ /_
  / /_/ / __ `/ ___/ ___/ __ \/ __ \/ __ \   /  |/ / _ \/ ___/ __/
 / _, _/ /_/ / /__/ /__/ /_/ / /_/ / / / /  / /|  /  __(__  ) /_
/_/ |_|\__,_/\___/\___/\____/\____/_/ /_/  /_/ |_/\___/____/\__/
```

# Raccoon Nest

Raccoon Nest is my home lab for running personal services and local AI. A mini PC handles storage, backups and apps. A separate GPU workstation runs models and notebooks when I need them.

Tailscale connects my devices to both machines. SSH, photos, documents, the password vault, Git and AI tools are private by default. Cloudflare Tunnel publishes web apps that visitors need to reach, such as my site and booking page. In Coolify, I choose private or public access by setting the app’s hostname.

This repo contains the [build plan](plan/) and [example configs](examples/). The examples still need end-to-end testing on the servers.

| Start here | What you'll find |
| --- | --- |
| [Architecture](plan/00-architecture.md) | The two hosts, service priorities and rollout order |
| [Coolify web routes](plan/60-runbooks/coolify-ingress.md) | Set up private and public app domains once |
| [Network](plan/40-network.md) | Tailscale access, public routes and firewall rules |
| [Service ports](plan/30-services/ports.md) | Endpoints and access by service |
| [Runbooks](plan/60-runbooks/) | Setup, backups, recovery and maintenance |

[Tim Borovkov](https://timb.dev) · [MIT license](LICENSE)
