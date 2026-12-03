#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
docker compose pull
docker compose --profile mcp up -d
docker compose ps
echo "updated. Migrations run automatically in the migrate service."
