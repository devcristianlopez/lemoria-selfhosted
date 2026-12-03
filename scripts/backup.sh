#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
BACKUP_DIR="${LEMORIA_BACKUP_DIR:-./backups}"
RETENTION_DAYS="${LEMORIA_BACKUP_RETENTION_DAYS:-14}"
STAMP="$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BACKUP_DIR"
docker compose exec -T db pg_dump -U "${POSTGRES_USER:-lemoria}" -Fc "${POSTGRES_DB:-lemoria}" \
  > "${BACKUP_DIR}/lemoria-${STAMP}.dump"
chmod 600 "${BACKUP_DIR}/lemoria-${STAMP}.dump"
find "$BACKUP_DIR" -name 'lemoria-*.dump' -type f -mtime "+${RETENTION_DAYS}" -delete
echo "backup: ${BACKUP_DIR}/lemoria-${STAMP}.dump"
