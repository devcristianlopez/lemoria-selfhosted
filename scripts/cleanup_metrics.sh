#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
RETENTION_DAYS="${LEMORIA_METRICS_RETENTION_DAYS:-90}"
docker compose exec -T db psql -U "${POSTGRES_USER:-lemoria}" -d "${POSTGRES_DB:-lemoria}" \
  -c "DELETE FROM request_metrics WHERE created_at < now() - interval '${RETENTION_DAYS} days';"
