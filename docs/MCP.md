# Connect agents over MCP

The stack exposes an MCP server over **Streamable HTTP** at:

```
http://YOUR_HOST:8090/mcp
```

Every MCP client authenticates with its **own Lemoria API key** in the `Authorization`
header. The server forwards it to the API, so project scope, role and audit are enforced
exactly as for REST.

## 1. Create an API key

In the app (`http://YOUR_HOST:3000`):

1. **API keys → Generate key**.
2. Name it after the employee or agent (`ana-laptop`, `claude-code`).
3. Pick a role: `read_only`, `member`, `developer` (default) or `admin`.
4. Copy the `lmk_...` value — it is shown once.

Project-scoped keys are the strongest isolation. For a single-project deployment you can
leave the key unscoped and set `LEMORIA_PROJECT_ID` on the MCP service.

## 2. OpenCode V2

`~/.config/opencode/opencode.json`:

```jsonc
{
  "$schema": "https://opencode.ai/config.json",
  "mcp": {
    "servers": {
      "lemoria": {
        "type": "remote",
        "url": "http://YOUR_HOST:8090/mcp",
        "oauth": false,
        "headers": { "Authorization": "Bearer {env:LEMORIA_API_KEY}" }
      }
    }
  }
}
```

```bash
export LEMORIA_API_KEY=lmk_...
opencode mcp list   # must say connected
```

## 3. Claude Code / Codex

```bash
claude mcp add lemoria --transport http \
  --url http://YOUR_HOST:8090/mcp \
  --header "Authorization: Bearer lmk_..."
```

Codex: add the same HTTP server with the `Authorization` header in its MCP settings.

## 4. Generic MCP client

```json
{
  "mcpServers": {
    "lemoria": {
      "type": "http",
      "url": "http://YOUR_HOST:8090/mcp",
      "headers": { "Authorization": "Bearer lmk_..." }
    }
  }
}
```

## What the agent sees

Tools: `memory_context`, `memory_search`, `memory_store`, `memory_get`, `memory_update`,
`memory_relate`, `memory_decide`, `memory_history`, `memory_archive`, `memory_analyze`,
`memory_propose`, `memory_proposals`, `memory_project_brief`.

Resources: project summary and policy (templated), memory type catalog, lifecycle guide.
Prompts: start/finish task, retrieve context, record decision/experience, review knowledge.

## Project id

Tools accept `project_id`. Find it in the app URL (`/app/projects/<uuid>`) or via the API:

```bash
curl -s http://localhost:8000/v1/projects?organization_id=$ORG \
  -H "authorization: Bearer $LMK_KEY"
```

For a single-project deployment, add to the `mcp` service:

```yaml
environment:
  LEMORIA_API_URL: http://api:8000
  LEMORIA_PROJECT_ID: <uuid>
```

## Minimal API test

```bash
curl -s http://localhost:8000/v1/context \
  -H "authorization: Bearer lmk_..." \
  -H 'content-type: application/json' \
  -d '{"project_id":"<uuid>","task":"add refunds to payments","token_budget":2000}'
```

## Troubleshooting

| Symptom | Cause |
|---|---|
| `401 Missing Authorization` | Client did not send the header |
| `403 project_scope_denied` | Key is restricted to another project |
| `connection refused` | `mcp` profile is not running: `docker compose --profile mcp up -d` |
| Tools missing | MCP client cached the server; reload it (`opencode mcp list`) |
