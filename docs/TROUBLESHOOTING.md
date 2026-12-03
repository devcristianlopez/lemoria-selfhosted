# Troubleshooting

## Images will not pull

`denied: requested access to the resource is denied`

The published GHCR packages are public. This error means you are pulling a private
mirror/tag, or Docker is holding stale credentials:

```bash
echo "$GH_TOKEN" | docker login ghcr.io -u YOUR_USER --password-stdin
```

`GH_TOKEN` needs `read:packages` for private mirrors.

## API is not healthy

```bash
docker compose ps
docker compose logs api migrate
curl -v http://localhost:8000/ready
```

- `database: error` → check `db` health and `POSTGRES_PASSWORD` in `.env`.
- `pgvector: missing` → the migration creates the extension; the database user must be
  allowed to create extensions (the bundled image/user is).
- Migration failed → read `docker compose logs migrate`; fix the env and rerun
  `docker compose up -d`.

## The app shows “API unavailable”

The web container reaches the API at `http://api:8000`; check `docker compose logs web` and
that `api` is healthy. `/admin` requires `LEMORIA_ADMIN_TOKEN` in both `api` and `web`.

## Login does not work

- Owner bootstrap: the installer prints the generated password once. If lost, create a new
  account with registration enabled, or reset the password hash:

  ```bash
  HASH=$(docker compose exec -T api python -c \
    "from lemoria_platform.core.security import hash_password; print(hash_password('new-password'))")
  docker compose exec -T db psql -U lemoria -d lemoria \
    -c "update users set password_hash='$HASH' where email='admin@example.com';"
  ```

- Check `LEMORIA_ALLOW_REGISTRATION` if signup is rejected.

## MCP connection fails

- Is the profile running? `docker compose --profile mcp up -d`.
- Port 8090 reachable from the client?
- Header `Authorization: Bearer lmk_...` present?
- `403 project_scope_denied` → the key belongs to another project.

## Emails do not arrive

Default is `console`: the message is in `docker compose logs api` and in
**/admin/emails**, but not delivered. Configure SMTP
([CONFIGURATION.md](CONFIGURATION.md#email)) and restart `api`/`worker`.

## Search returns nothing

- Confirm the project has memories (`/app/projects/<id>`).
- The API response field `degraded: true` means embeddings were unavailable; text search
  still works. Check the embedding provider/key and reindex.
- Changing `LEMORIA_EMBEDDING_DIMENSION` without a migration/reindex breaks vector search.

## Disk full

The database and backups grow with memory volume:

```bash
docker system df
du -sh backups
./scripts/cleanup_metrics.sh
```

Prune old backups and archive projects you no longer use.

## Collect diagnostics

```bash
docker compose ps
docker compose logs --tail=200 api worker web
curl -s http://localhost:8000/health
curl -s http://localhost:8000/ready
```
