# Backups and restore

The database is the only stateful component. Back it up; the containers are disposable.

## Manual backup

```bash
./scripts/backup.sh
```

Writes `./backups/lemoria-YYYYmmdd-HHMMSS.dump` (custom `pg_dump` format), mode 600, and
deletes dumps older than 14 days (`LEMORIA_BACKUP_RETENTION_DAYS`).

## Schedule it

```cron
15 3 * * * cd /opt/lemoria-selfhosted && ./scripts/backup.sh >> /var/log/lemoria-backup.log 2>&1
```

Copy the dumps off the host (S3, rclone, another machine). A backup on the same disk is not
a backup.

## Restore

```bash
./scripts/restore.sh backups/lemoria-20261203-031500.dump
```

It asks for confirmation, restores with `--clean --if-exists` and restarts the app
containers. Test a restore on a separate copy before you need it.

## What is not in the dump

- Container images (pull them again).
- `.env` (store secrets in a password manager).
- `./backups` themselves (copy off-host).

Embeddings are in the database, but they can be regenerated with
`POST /v1/jobs/reindex` if you change the embedding model.

## Verify

```bash
docker compose exec db psql -U lemoria -d lemoria -c "select count(*) from memories;"
docker compose exec db psql -U lemoria -d lemoria -c "select count(*) from organizations;"
```
