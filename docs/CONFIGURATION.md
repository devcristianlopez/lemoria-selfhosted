# Configuration

All settings are environment variables in `.env` (Compose interpolates them). After
changing values run:

```bash
docker compose up -d
```

## Core

| Variable | Default | Notes |
|---|---|---|
| `LEMORIA_VERSION` | `latest` | Pin an image tag for reproducible upgrades |
| `LEMORIA_ENV` | `production` | `development` for local debugging |
| `LEMORIA_PLATFORM_URL` | `http://localhost:3000` | Public URL used in emails and login links |
| `LEMORIA_SITE_URL` | falls back to `LEMORIA_PLATFORM_URL` | Public marketing/checkout URL (landing, signup, success) |
| `LEMORIA_SECRET_KEY` | generated | JWT signing key, ≥32 bytes |
| `LEMORIA_ADMIN_TOKEN` | generated | Internal ops API token (`X-Lemoria-Admin-Token`) |
| `DASHBOARD_USER` / `DASHBOARD_PASSWORD` | generated | HTTP Basic auth for `/admin` |
| `LEMORIA_ALLOW_REGISTRATION` | `true` | Turn off after creating accounts |
| `LEMORIA_LOG_LEVEL` | `INFO` | |

## Ports

| Variable | Default |
|---|---|
| `API_PORT` | `8000` |
| `WEB_PORT` | `3000` |
| `MCP_PORT` | `8090` |

Postgres is not published to the host. Use `docker compose exec db psql -U lemoria -d lemoria`.

## Database

| Variable | Default |
|---|---|
| `POSTGRES_USER` | `lemoria` |
| `POSTGRES_PASSWORD` | generated |
| `POSTGRES_DB` | `lemoria` |

The database URL is built from these values inside `docker-compose.yml`.

## LLM analysis

The stack works with no key. The deterministic analyzer extracts facts, decisions,
procedures and events; confidence is lower than an LLM.

| Variable | Default | Notes |
|---|---|---|
| `LEMORIA_LLM_PROVIDER` | `heuristic` | `heuristic`, `openai`, `anthropic` |
| `LEMORIA_LLM_MODEL` | `gpt-4o-mini` | Provider-specific |
| `LEMORIA_LLM_API_KEY` | empty | Required for `openai`/`anthropic` |
| `LEMORIA_LLM_BASE_URL` | OpenAI | Any OpenAI-compatible endpoint (Ollama, Groq, etc.) |
| `LEMORIA_AUTONOMY_LEVEL` | `semiautomatic` | `supervised`, `semiautomatic`, `autonomous` |

## Embeddings

| Variable | Default | Notes |
|---|---|---|
| `LEMORIA_EMBEDDING_PROVIDER` | `local` | `local` (offline) or `openai` |
| `LEMORIA_EMBEDDING_MODEL` | `text-embedding-3-small` | |
| `LEMORIA_EMBEDDING_DIMENSION` | `1536` | **Must match the database column** |
| `LEMORIA_EMBEDDING_API_KEY` | empty | |
| `LEMORIA_EMBEDDING_BASE_URL` | OpenAI | |

Changing the embedding model or dimension requires a migration and reindex:

```bash
# after updating LEMORIA_EMBEDDING_DIMENSION (requires a new column migration)
curl -X POST http://localhost:8000/v1/jobs/reindex \
  -H "authorization: Bearer $TOKEN" -H 'content-type: application/json' \
  -d '{"project_id":"<uuid>","force":true}'
```

For most self-hosted setups, keep `local` and 1536.

## Email

Default is `console`: emails (credentials, invitations) are written to the API log and to
the internal outbox (`/admin/emails`); nothing is delivered.

Enable SMTP:

```env
LEMORIA_EMAIL_PROVIDER=smtp
LEMORIA_SMTP_HOST=smtp.example.com
LEMORIA_SMTP_PORT=587
LEMORIA_SMTP_USER=...
LEMORIA_SMTP_PASSWORD=...
LEMORIA_SMTP_FROM=Lemoria <no-reply@example.com>
LEMORIA_SMTP_STARTTLS=true
```

Then `docker compose up -d api worker`.

## Billing

Self-hosted is free and uses demo checkout. Leave:

```env
LEMORIA_BILLING_PROVIDER=demo
LEMORIA_BILLING_DEMO=true
```

If you operate a commercial instance, the cloud configuration supports Polar and Stripe;
see the platform repository's `docs/PAYMENTS.md`.

## Backups / retention

| Variable | Default |
|---|---|
| `LEMORIA_BACKUP_DIR` | `./backups` |
| `LEMORIA_BACKUP_RETENTION_DAYS` | `14` |
| `LEMORIA_METRICS_RETENTION_DAYS` | `90` |
