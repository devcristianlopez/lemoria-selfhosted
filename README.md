# Lemoria — self-hosted

**Your agents work. Lemoria remembers.**

This repository installs the self-hosted **Lemoria** platform: persistent, shared memory
for AI agents and engineering teams. It runs from prebuilt container images with a single
Postgres database (pgvector), an API, a worker, an MCP server and a web app.

- Cloud version: <https://lemoria.org> · app <https://platform.lemoria.org>
- Platform source (private): `github.com/devcristianlopez/lemoria-platform`
- Images: `ghcr.io/devcristianlopez/lemoria-platform` and `-web`
  (multi-arch: `linux/amd64` and `linux/arm64`)

## Quickstart

Requirements: Docker Engine 24+ with Compose v2, 2 GB RAM, 10 GB disk.

The published images are public on GHCR; no login is required.

```bash
git clone https://github.com/devcristianlopez/lemoria-selfhosted.git
cd lemoria-selfhosted
./install.sh
```

The installer generates secrets, pulls the images, starts the stack and bootstraps an
owner account. It prints:

- App: `http://localhost:3000`
- API docs: `http://localhost:8000/docs`
- Internal ops: `http://localhost:3000/admin`
- Owner email and password
- Admin dashboard credentials

```bash
docker compose ps
docker compose logs -f api worker web
```

## What you get

| Service | Purpose |
|---|---|
| `db` | PostgreSQL 16 + pgvector, the only source of truth |
| `migrate` | One-shot Alembic migration runner |
| `api` | FastAPI REST API + OpenAPI docs |
| `worker` | Async analysis, consolidation and reindex jobs |
| `mcp` | MCP streamable HTTP for agents (profile `mcp`) |
| `web` | Landing, customer workspace (`/app`) and internal ops (`/admin`) |

Memory types: episodic, semantic, procedural and decisions. Hybrid search (pgvector +
full-text), versioning, provenance, approval workflow, audit, usage and an internal
observability dashboard.

## Connect an agent

1. In the app: **API keys → Generate key**. Pick the role and copy the `lmk_...` value.
2. Point the MCP client at `http://YOUR_HOST:8090/mcp` with
   `Authorization: Bearer lmk_...`.
3. Pass the project id in tool calls, or set `LEMORIA_PROJECT_ID` on the MCP service for a
   single-project deployment.

See [docs/MCP.md](docs/MCP.md) for OpenCode, Claude Code and Codex examples.

## Telemetry (opt-in)

`install.sh` asks once whether to send an **aggregate heartbeat** (one per day): version,
counts of organizations/users/projects/memories/API keys/requests and an optional contact
email. It never sends memory content, titles, prompts, API keys or hostnames. Press Enter
to decline.

To enable or disable it later, edit `.env` and restart the worker:

```bash
LEMORIA_TELEMETRY_ENABLED=true
LEMORIA_TELEMETRY_INSTALL_ID=<uuid>
LEMORIA_TELEMETRY_EMAIL=ops@example.com   # optional
docker compose up -d worker
```

Details: <https://docs.lemoria.org/docs/telemetry>.

## Operations

```bash
./scripts/backup.sh                 # pg_dump to ./backups, 14-day retention
./scripts/restore.sh <file.dump>    # destructive restore
./scripts/update.sh                 # pull images and restart
docker compose logs -f api worker
```

Details: [install](docs/INSTALL.md) · [configuration](docs/CONFIGURATION.md) ·
[MCP](docs/MCP.md) · [backups](docs/BACKUP.md) · [upgrades](docs/UPGRADE.md) ·
[security](docs/SECURITY.md) · [troubleshooting](docs/TROUBLESHOOTING.md).

## Notes

- Self-hosted uses the **Community** plan: **1 project, 3 members, 3 API keys** and
  unlimited memories; billing is disabled (demo mode). The commercial cloud is separate and
  adds projects, members, SSO and managed operations.
- Access requests made from the landing are queued for the operator; `install.sh` stores the
  contact email you provide so those requests reach you, not the project author.
- The default analyzer is deterministic (`heuristic`) and embeddings are local, so the
  stack works without any AI provider key. Add an LLM key in `.env` when you want richer
  extraction.
- Registration is open on first boot so you can create accounts. Disable it after setup
  (`LEMORIA_ALLOW_REGISTRATION=false`) and invite users from the app.

## License

Apache-2.0.
