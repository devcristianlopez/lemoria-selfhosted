# Upgrades

## Before upgrading

```bash
./scripts/backup.sh
```

## Upgrade to the latest image

```bash
./scripts/update.sh
```

It pulls the `latest` images, recreates the containers and runs the `migrate` service
(migrations are additive). API and worker restart automatically.

## Pin a version

For reproducible deployments, set a tag instead of `latest`:

```env
LEMORIA_VERSION=0.5.1
```

Then `docker compose pull && docker compose up -d`. Tags are published for releases
(`v0.5.1` → `0.5.1`) and `latest` follows `main`.

## Rollback

1. Set `LEMORIA_VERSION` to the previous tag.
2. `docker compose pull && docker compose up -d`.
3. If the new version ran migrations that are not backwards compatible, restore the
   backup taken before the upgrade.

## Changing embeddings

Changing the embedding provider or dimension requires a schema migration and a reindex;
see [CONFIGURATION.md](CONFIGURATION.md#embeddings). Plan it as a maintenance window.

## Health check

```bash
docker compose ps
curl -fsS http://localhost:8000/ready
```
