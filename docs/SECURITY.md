# Security

## Protect the secrets

`.env` contains the JWT signing key, database password, internal admin token and dashboard
password. It is mode 600 and git-ignored. Keep a copy in your password manager; losing
`LEMORIA_SECRET_KEY` invalidates sessions (API keys keep working).

Rotate:

- **User password:** Settings → Change password in the app.
- **API key:** create a new one, update the agent, revoke the old one.
- **Dashboard password:** edit `DASHBOARD_PASSWORD` and `docker compose up -d web`.
- **Internal admin token:** edit `LEMORIA_ADMIN_TOKEN` and restart `api`/`worker`/`web`.
- **JWT secret:** edit `LEMORIA_SECRET_KEY` and restart `api`/`worker` (all sessions end).

## Network exposure

- Expose only the web app (3000) and, if used, the API (8000) and MCP (8090) through a
  reverse proxy with TLS. Never expose Postgres (it is not published by this compose file).
- The internal ops dashboard `/admin` is protected by HTTP Basic plus the admin token held
  by the web container. Restrict it at the proxy (VPN, IP allowlist, Cloudflare Access) if
  possible.
- If the API is public, keep registration disabled after onboarding and rate limiting in
  front (Cloudflare or a reverse proxy).

## Accounts and permissions

- Roles: `owner`, `admin`, `developer`, `member`, `read_only`.
- Project-scoped API keys are the strongest isolation; use one key per employee/agent.
- Invite only the people who need access; review members periodically.
- Self-hosted `free` plan is unlimited, so the UI does not enforce seat limits. Use process
  and audit, not plan limits.

## Data and audit

- Every mutation is recorded in the append-only audit log (`/admin/activity`).
- Memories keep versions and provenance; decisions keep supersession history.
- Emails delivered through SMTP are stored redacted; the console/outbox mode is for
  testing only.

## Hardening checklist

1. TLS everywhere; no plain HTTP on the public internet.
2. Strong, unique secrets in `.env`; no defaults.
3. `LEMORIA_ALLOW_REGISTRATION=false` after creating accounts.
4. Backups off-host and restore-tested.
5. Keep images updated (`./scripts/update.sh`).
6. Restrict `/admin` at the proxy.
7. Review audit logs and API keys monthly.
8. Set `LEMORIA_ADMIN_TOKEN` to a long random value (installer does).
