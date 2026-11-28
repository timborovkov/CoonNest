# Set up private AI services

Get [Ollama running on the AI host](full-setup-ai.md#step-9-install-ollama). Deploy one chat UI first and add other services as you need them.

## Ollama over Tailscale

Ollama listens on loopback by default. Give the owner a private HTTPS endpoint on the AI host.

```bash
curl --fail http://127.0.0.1:11434/api/tags
sudo tailscale serve --bg --https=11435 http://127.0.0.1:11434
```

From an owner device, open `https://raccoonnest-ai-1.<tailnet>.ts.net:11435/api/tags`. Ollama relies on the network grant for remote authentication. Review the grant before sharing any AI host port.

## Chat UIs and the host gateway

The Open WebUI and LibreChat examples use `host.docker.internal:11434`. On Linux, a container reaches a Docker bridge address through that alias. A loopback-only Ollama listener cannot receive that connection.

If deploying either example on the same host, first verify UFW defaults to deny incoming and has no broad LAN allow rules. Allow TCP 11434 only from the Docker bridge interfaces used by those UIs. For each network, inspect its driver options and subnet with `docker network inspect`. A user-defined bridge without a custom interface name uses `br-` plus the first 12 characters of the network ID. Allow that subnet on that interface:

```bash
sudo ufw allow in on <bridge-interface> from <bridge-cidr> to any port 11434 proto tcp
```

Set `OLLAMA_HOST=0.0.0.0:11434` in the Ollama systemd override and restart Ollama. Keep raw port 11434 denied in the tailnet policy. Verify the UI can list and use a model, and that the raw port is unreachable from the LAN and other tailnet devices. If the UIs are removed, return Ollama to loopback and remove their firewall rules. Recheck the bridge after recreating a Compose network.

## Private web endpoints

Deploy from the [Compose examples](../../examples/compose-templates/). Mount persistent data before starting each service. For each service you use, run `sudo tailscale serve --bg --https=<port> http://127.0.0.1:<port>` on the AI host with its assigned port.

| Service | Port | Setup |
| --- | ---: | --- |
| Open WebUI | 3001 | Create the first admin account and keep later signups disabled |
| LibreChat | 3081 | Create its LibreChat config file before deploying and configure the [Ollama endpoint](https://www.librechat.ai/docs/configuration/librechat_yaml/ai_endpoints/ollama) |
| ComfyUI | 8188 | Use a GPU-capable image and allow time for model downloads |
| Kokoro | 8880 | Verify one short TTS request |
| Jupyter | 8888 | Set a Jupyter token and verify GPU access in a notebook |
| Whisper | 9000 | Verify one short transcription request |

Test access from a trusted device, a device without the grant and a LAN device disconnected from Tailscale. [Service ports](../30-services/ports.md) · [OpenCode](opencode-setup.md)
