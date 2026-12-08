#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

say() { printf '%s\n' "$*"; }
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

command -v docker >/dev/null || fail "Docker is required: https://docs.docker.com/engine/install/"
docker compose version >/dev/null 2>&1 || fail "Docker Compose v2 is required (docker compose)."

CREATED_ENV="no"
if [ ! -f .env ]; then
  CREATED_ENV="yes"
  say "Generating .env with random secrets..."
  cp .env.example .env
  DB_PASS="$(openssl rand -hex 24)"
  SECRET="$(openssl rand -hex 32)"
  ADMIN_TOKEN="$(openssl rand -hex 32)"
  DASH_PASS="$(openssl rand -base64 18 | tr -d '/+=' | cut -c1-20)"
  sed -i "s|^POSTGRES_PASSWORD=.*|POSTGRES_PASSWORD=${DB_PASS}|" .env
  sed -i "s|^LEMORIA_SECRET_KEY=.*|LEMORIA_SECRET_KEY=${SECRET}|" .env
  sed -i "s|^LEMORIA_ADMIN_TOKEN=.*|LEMORIA_ADMIN_TOKEN=${ADMIN_TOKEN}|" .env
  sed -i "s|^DASHBOARD_PASSWORD=.*|DASHBOARD_PASSWORD=${DASH_PASS}|" .env
  chmod 600 .env
else
  say "Using existing .env"
fi

# ----- Telemetry and contact (fresh installs only) -------------------------
if [ "$CREATED_ENV" = "yes" ]; then
  CONTACT_EMAIL="${LEMORIA_CONTACT_EMAIL:-}"
  TELEMETRY_ENABLED="${LEMORIA_TELEMETRY_ENABLED:-}"
  if [ -t 0 ]; then
    say ""
    say "Telemetry (optional): one aggregate heartbeat per day (version, counts and"
    say "an optional contact email). It never includes memory content, prompts, API"
    say "keys or hostnames."
    if [ -z "$CONTACT_EMAIL" ]; then
      read -rp "  Contact email for security notices and access requests (optional): " CONTACT_EMAIL || true
    fi
    if [ -z "$TELEMETRY_ENABLED" ]; then
      read -rp "  Send anonymous usage stats once a day? [y/N]: " TELEMETRY_ANSWER || true
      case "${TELEMETRY_ANSWER:-n}" in
        [yY]*) TELEMETRY_ENABLED="true" ;;
        *) TELEMETRY_ENABLED="false" ;;
      esac
    fi
  fi
  TELEMETRY_ENABLED="${TELEMETRY_ENABLED:-false}"

  {
    echo ""
    echo "# --- telemetry (opt-in, aggregate only) ---"
    echo "LEMORIA_TELEMETRY_ENABLED=${TELEMETRY_ENABLED}"
    if [ "$TELEMETRY_ENABLED" = "true" ]; then
      if [ -r /proc/sys/kernel/random/uuid ]; then
        INSTALL_ID="$(cat /proc/sys/kernel/random/uuid)"
      else
        HEX="$(openssl rand -hex 16)"
        INSTALL_ID="${HEX:0:8}-${HEX:8:4}-${HEX:12:4}-${HEX:16:4}-${HEX:20:12}"
      fi
      echo "LEMORIA_TELEMETRY_INSTALL_ID=${INSTALL_ID}"
    fi
    if [ -n "$CONTACT_EMAIL" ]; then
      echo "LEMORIA_TELEMETRY_EMAIL=${CONTACT_EMAIL}"
      echo "LEMORIA_ACCESS_EMAIL=${CONTACT_EMAIL}"
    fi
  } >> .env
fi

API_PORT="$(grep -E '^API_PORT=' .env | cut -d= -f2)"
WEB_PORT="$(grep -E '^WEB_PORT=' .env | cut -d= -f2)"
API_PORT="${API_PORT:-8000}"
WEB_PORT="${WEB_PORT:-3000}"

say "Pulling images (ghcr.io)..."
if ! docker compose pull; then
  fail "Could not pull the images. If the packages are private, run: echo \$GH_TOKEN | docker login ghcr.io -u YOUR_USER --password-stdin"
fi

say "Starting Lemoria..."
docker compose --profile mcp up -d

say "Waiting for the API..."
for _ in $(seq 1 60); do
  if curl -fsS "http://localhost:${API_PORT}/health" >/dev/null 2>&1; then break; fi
  sleep 2
done
curl -fsS "http://localhost:${API_PORT}/health" >/dev/null || fail "API did not become healthy. Check: docker compose logs api"

BOOTSTRAP_EMAIL="${LEMORIA_BOOTSTRAP_EMAIL:-admin@example.com}"
BOOTSTRAP_PASSWORD="${LEMORIA_BOOTSTRAP_PASSWORD:-$(openssl rand -base64 12 | tr -d '/+=')}"
CREATED="no"
BODY="$(printf '{"email":"%s","password":"%s","full_name":"Administrator","organization_name":"Lemoria"}' "$BOOTSTRAP_EMAIL" "$BOOTSTRAP_PASSWORD")"
RESPONSE="$(curl -sS -o /tmp/lemoria-bootstrap.$$ -w '%{http_code}' -X POST "http://localhost:${API_PORT}/v1/auth/register" -H 'content-type: application/json' -d "$BODY" || true)"
if [ "$RESPONSE" = "201" ]; then
  CREATED="yes"
elif [ "$RESPONSE" = "409" ]; then
  say "Bootstrap account already exists; keeping its password."
else
  say "Could not create the bootstrap account (HTTP ${RESPONSE:-error}). Register from the web UI."
  sed -n '1,5p' /tmp/lemoria-bootstrap.$$ 2>/dev/null || true
fi
rm -f /tmp/lemoria-bootstrap.$$

say ""
say "============================================================"
say " Lemoria is running"
say "============================================================"
say " App:               http://localhost:${WEB_PORT}"
say " API docs:          http://localhost:${API_PORT}/docs"
say " Internal ops:      http://localhost:${WEB_PORT}/admin"
say " MCP (HTTP):        http://localhost:8090/mcp  (profile mcp)"
say ""
if [ "$CREATED" = "yes" ]; then
  say " Owner login:"
  say "   Email:    ${BOOTSTRAP_EMAIL}"
  say "   Password: ${BOOTSTRAP_PASSWORD}"
fi
say ""
say " Admin dashboard:"
say "   User:     $(grep -E '^DASHBOARD_USER=' .env | cut -d= -f2)"
say "   Password: $(grep -E '^DASHBOARD_PASSWORD=' .env | cut -d= -f2)"
say ""
say " Next steps:"
say "   1. Open the App and change the owner password (Settings)."
say "   2. Set LEMORIA_PLATFORM_URL to your public URL in .env and restart."
say "   3. Disable self-registration after creating your accounts:"
say "      LEMORIA_ALLOW_REGISTRATION=false  then  docker compose up -d api worker"
say "   4. Backups: ./scripts/backup.sh (add it to cron)."
say "   5. Agents: see docs/MCP.md."
say "============================================================"
