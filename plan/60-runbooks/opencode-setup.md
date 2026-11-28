# Use Ollama from OpenCode

Join the tailnet from your laptop. First verify Ollama is reachable at `https://raccoonnest-ai-1.<tailnet>.ts.net:11435/api/tags` and lists a model you intend to use.

For the OpenCode version with built-in Ollama discovery, merge this into its config and replace the tailnet placeholder:

```json
{
  "$schema": "https://opencode.ai/config.json",
  "providers": {
    "ollama": {
      "settings": {
        "baseURL": "https://raccoonnest-ai-1.<tailnet>.ts.net:11435/v1"
      }
    }
  }
}
```

Open OpenCode, run `/models` and make a test request. If the endpoint works but the model fails, inspect the Ollama logs on the AI host for loading or memory errors. For older OpenCode versions, use the matching provider documentation. [OpenCode Ollama provider](https://opencode.ai/docs/providers/#ollama)
