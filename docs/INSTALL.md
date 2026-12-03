# Install

## Requirements

- Docker Engine 24+ and Docker Compose v2 (`docker compose version`).
- 2 CPU, 2 GB RAM, 10 GB disk (more for large memory volumes).
- Outbound HTTPS to pull images (`ghcr.io`).
- Optional: a domain and a reverse proxy for TLS.

## Automated install

```bash
git clone https://github.com/devcristianlopez/lemoria-selfhosted.git
cd lemoria-selfhosted
./install.sh
```

The script:

1. Creates `.env` with random `POSTGRES_PASSWORD`, `LEMORIA_SECRET_KEY`,
   `LEMORIA_ADMIN_TOKEN` and `DASHBOARD_PASSWORD`.
2. Pulls `ghcr.io/devcristianlopez/lemoria-platform` and `-web`.
3. Runs migrations and starts `api`, `worker`, `mcp` and `web`.
4. Waits for the API and creates the owner account `admin@example.com` with a generated
   password (unless it already exists).
5. Prints the URLs and credentials.

Environment overrides for the bootstrap account:

```bash
LEMORIA_BOOTSTRAP_EMAIL=you@example.com \
LEMORIA_BOOTSTRAP_PASSWORD='a-strong-password' \
./install.sh
```

## Manual install

```bash
cp .env.example .env
# edit .env: secrets, platform URL, ports, providers
docker compose --profile mcp up -d
```

Open `http://localhost:3000` and either use the bootstrapped account from the installer or
register a new account (registration is enabled by default).

## Mirrored or private images

The published GHCR packages are public, so a normal install needs no registry login.
If you mirror the images into a private registry or build your own tags, authenticate
once:

```bash
echo "$GH_TOKEN" | docker login ghcr.io -u YOUR_GITHUB_USER --password-stdin
```

`GH_TOKEN` needs `read:packages`. Then run `./install.sh` or `docker compose pull`.

## Domain, TLS and reverse proxy

Set the public URL so emails and links point to the right place:

```env
LEMORIA_PLATFORM_URL=https://lemoria.example.com
API_PORT=8000
WEB_PORT=3000
```

Restart with `docker compose up -d`.

Caddy example (`/etc/caddy/Caddyfile`):

```caddyfile
lemoria.example.com {
    reverse_proxy 127.0.0.1:3000
}

api.lemoria.example.com {
    reverse_proxy 127.0.0.1:8000
}

mcp.lemoria.example.com {
    reverse_proxy 127.0.0.1:8090
}
```

If the proxy runs on another host, bind the services to the LAN interface instead of
localhost and open only the proxy ports publicly. Keep Postgres unexposed.

## First-run checklist

1. Log in with the bootstrapped owner account; change the password in **Settings**.
2. Create a project.
3. Generate an API key and connect your agent ([docs/MCP.md](MCP.md)).
4. Set `LEMORIA_PLATFORM_URL` to the public URL.
5. Configure SMTP if you want invitation/credential emails
   ([docs/CONFIGURATION.md](CONFIGURATION.md#email)).
6. Disable self-registration after creating accounts:

   ```env
   LEMORIA_ALLOW_REGISTRATION=false
   ```

   then `docker compose up -d api worker`.
7. Schedule backups ([docs/BACKUP.md](BACKUP.md)).
