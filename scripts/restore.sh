#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
FILE="${1:-}"
[ -n "$FILE" ] || { echo "usage: ./scripts/restore.sh backups/lemoria-YYYYmmdd-HHMMSS.dump" >&2; exit 1; }
[ -f "$FILE" ] || { echo "file not found: $FILE" >&2; exit 1; }
echo "This will REPLACE the current Lemoria database."
read -r -p "Type 'restore' to continue: " ANSWER
[ "$ANSWER" = "restore" ] || { echo "aborted"; exit 1; }
docker compose exec -T db pg_restore -U "${POSTGRES_USER:-lemoria}" -d "${POSTGRES_DB:-lemoria}" \
  --clean --if-exists < "$FILE"
docker compose restart api worker web
echo "restore complete"
