# Architecture

```text
                 ┌────────────────────────────────────────────┐
  agents         │  mcp  (streamable HTTP :8090)               │
  (MCP) ────────▶│   forwards each caller's Authorization      │
                 └───────────────┬────────────────────────────┘
                                 │ REST
  browser ──────▶ web (:3000) ───┤
  (app/admin)     Next.js        │
                                 ▼
                 ┌────────────────────────────────────────────┐
                 │  api  (FastAPI :8000)                       │
                 │  auth · RBAC · project scope · memory ·     │
                 │  search · context · intelligence · audit    │
                 └───────────────┬────────────────────────────┘
                                 │
                 ┌───────────────▼────────────────────────────┐
                 │  worker  (analysis / consolidation jobs)    │
                 └───────────────┬────────────────────────────┘
                                 │
                 ┌───────────────▼────────────────────────────┐
                 │  PostgreSQL 16 + pgvector                   │
                 │  tenant data · JSONB · FTS · vectors · jobs │
                 └────────────────────────────────────────────┘
```

## Services

| Service | Stateless? | Notes |
|---|---|---|
| `db` | No | Only stateful service; volume `lemoria_selfhosted_pgdata` |
| `migrate` | Yes (one-shot) | Runs Alembic before API/worker start |
| `api` | Yes | Scale horizontally behind a proxy if needed |
| `worker` | Yes | Scale horizontally; uses `FOR UPDATE SKIP LOCKED` |
| `mcp` | Yes | Thin client over the REST API; per-caller credentials |
| `web` | Yes | Landing, customer workspace and internal ops |

The MCP server never touches the database. Every tool call goes through the REST API, so
permissions, project scope and audit are identical for agents and humans.

## Data

- `memories`, `memory_versions`, `memory_relations`, `decisions`, `memory_sources`
- `organizations`, `users`, `memberships`, `teams`, `projects`, `agents`, `api_keys`
- `memory_proposals`, `analysis_jobs`, `policies`, `audit_logs`, `usage_records`,
  `request_metrics`, `email_logs`

Embeddings are indexes, not source of truth; they can be regenerated.

## Request flow

**Structured write:** auth → project scope → rule engine → provenance → embedding →
memory + audit.

**Intake:** raw text → rule engine → job (`202`) → worker → analyzer (LLM or heuristic) →
validator (duplicates/conflicts) → proposal → policy (auto-apply or human review) →
consolidator → memory/decision/relations.

**Retrieval:** pgvector + full-text → RRF fusion → permission/validity filters → results;
the Context Builder pins decisions/constraints and packs a token budget.

## Scaling

- API and worker are stateless: run more replicas behind a proxy.
- Postgres is the bottleneck: increase resources, use a read replica for search later.
- The internal dashboard stores request metrics in Postgres; prune with
  `./scripts/cleanup_metrics.sh` (90 days by default).
- Job queue lives in Postgres; no Redis required.

## More

- Platform repository: full architecture, ADRs, API and MCP reference.
- `http://YOUR_HOST:8000/docs` exposes the OpenAPI contract for your instance.
