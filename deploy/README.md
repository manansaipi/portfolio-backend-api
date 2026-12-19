# Deploying to the VPS

The API runs as one small Docker container on the Automatiese VPS (`automatiese-admin` in `~/.ssh/config`).
It shares that server's MySQL and nginx with Automatiese, so it's capped to stay out of the way.

```
browser ──https──▶ automatiese-nginx ──▶ portfolio-api (FastAPI, 1 worker)
                   (api.manansaipi.com)          │
                                                 ▼
                                    automatiese-mysql → database portfolio_db
```

| What | Where / value |
|---|---|
| Public URL | `https://api.manansaipi.com` |
| Container | `portfolio-api`, limited to 256 MB RAM, 0.5 CPU, 128 processes (about 160 MB at idle) |
| Image | `ghcr.io/manansaipi/portfolio-backend-api` (`:latest` and `:<commit sha>`), built by GitHub Actions |
| Files on the server | `/opt/portfolio/`: `docker-compose.yml` (copy of `deploy/docker-compose.vps.yml`), `.env`, `uploads/` |
| Database | `portfolio_db` on the `automatiese-mysql` container. User `portfolio_user@172.18.%`, which can only access `portfolio_db` and is limited to 10 connections |
| DB password | `/opt/portfolio/db.secret` (root-only) |
| nginx config | the two `api.manansaipi.com` server blocks in Automatiese's nginx.conf. Source of truth: the **automatiese-ops** repo, `deploy/production/nginx.conf` (copy in `nginx-portfolio.conf`). Edit it there, not only on the server, or the next config deploy overwrites it |
| TLS cert | Let's Encrypt `/etc/letsencrypt/live/api.manansaipi.com`, renewed by the host's `certbot.timer` (webroot, nginx reload hook) |

MySQL is **not** exposed to the internet. Port 3306 is bound to `127.0.0.1` only.

## CI/CD: every push to `main` deploys

`.github/workflows/deploy.yml`:

1. **build**: builds the image on GitHub, starts it against a throwaway MySQL, checks that `/` and `/api/experiences/` answer, then pushes it to GHCR.
2. **deploy**: SSHes to the VPS as `deploy` with a key that can **only** run `/usr/local/bin/portfolio-deploy`.
   That script pulls the new image, recreates `portfolio-api`, and waits until it's healthy. Automatiese isn't touched.
3. **verify**: `https://api.manansaipi.com/api/keep-alive` must report `"database":"connected"`.

The VPS never builds anything, so deploys cost it only the pull and restart (a few seconds).

Manual redeploy (same workflow): `./deploy/deploy.sh` (needs `gh`), or **Actions → Deploy to VPS → Run workflow**.

Roll back to an earlier build:

```bash
ssh automatiese-admin
cd /opt/portfolio
docker pull ghcr.io/manansaipi/portfolio-backend-api:<old-sha>
docker tag  ghcr.io/manansaipi/portfolio-backend-api:<old-sha> ghcr.io/manansaipi/portfolio-backend-api:latest
docker compose up -d
```

### Repository secrets (Settings → Secrets and variables → Actions)

| Secret | Value |
|---|---|
| `SSH_HOST` | `148.230.102.186` |
| `SSH_USER` | `deploy` |
| `SSH_PRIVATE_KEY` | private half of the `github-actions portfolio-deploy` ed25519 key |
| `SSH_KNOWN_HOSTS` | output of `ssh-keyscan 148.230.102.186` (pins the server's host key) |
| `BACKEND_URL` | `https://api.manansaipi.com` (used by the backup workflow) |
| `BACKUP_SECRET_KEY` | unchanged |

Its public half is in `/home/deploy/.ssh/authorized_keys` on the VPS as
`command="/usr/local/bin/portfolio-deploy",no-port-forwarding,no-agent-forwarding,no-X11-forwarding,no-pty ssh-ed25519 …`.
To rotate it, generate a new key, replace that line and the secret.
`portfolio-deploy` is versioned in the automatiese-ops repo under `host/usr/local/bin/`.

## Change environment variables

```bash
ssh automatiese-admin
nano /opt/portfolio/.env      # values containing `$` (e.g. ADMIN_PASSWORD_HASH) must be in 'single quotes'
cd /opt/portfolio && docker compose up -d
```

## Everyday commands (on the VPS)

```bash
docker logs -f --tail 100 portfolio-api               # logs
docker stats --no-stream portfolio-api                # memory / CPU
cd /opt/portfolio && docker compose restart           # restart
```

Open a MySQL shell for the portfolio database:

```bash
docker exec -it automatiese-mysql sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD" portfolio_db'
```

From your laptop (DBeaver etc.), use an SSH tunnel: `ssh -L 3307:127.0.0.1:3306 automatiese-admin`, then connect to `127.0.0.1:3307`.

## History

- **2026-12-19:** moved from FastAPI Cloud + Aiven MySQL to this VPS. FastAPI Cloud is shut down; Aiven is scheduled to shut
  down on 2026-12-21. The `keep_alive.yml` workflow, which only kept those free services awake, was removed.

## Backups

The `Daily Database Backup` GitHub Action calls `GET /api/backup/export` every night and stores an encrypted copy in this repo's Releases.
Its `BACKEND_URL` secret must be `https://api.manansaipi.com`.

To restore a SQL dump into `portfolio_db`:

```bash
docker exec -i automatiese-mysql sh -c 'mysql -uroot -p"$MYSQL_ROOT_PASSWORD" portfolio_db' < dump.sql
```

## First-time setup (already done, kept for reference)

1. Database and user:
   ```sql
   CREATE DATABASE portfolio_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
   CREATE USER 'portfolio_user'@'172.18.%' IDENTIFIED BY '<random>' WITH MAX_USER_CONNECTIONS 10;
   GRANT ALL PRIVILEGES ON portfolio_db.* TO 'portfolio_user'@'172.18.%';
   ```
2. Data copied from Aiven with the MySQL 8 client (`mysqldump --single-transaction --set-gtid-purged=OFF --no-tablespaces`), imported into `portfolio_db`.
   Old `https://portofolio-backend-api.fastapicloud.dev` links in `writings.content` were rewritten to `https://api.manansaipi.com`.
3. `/opt/portfolio/.env` = the old backend env with
   `DATABASE_URL=mysql+pymysql://portfolio_user:<password>@production-mysql:3306/portfolio_db?charset=utf8mb4`.
   `/opt/portfolio` and `.env` are `root:deploy`, mode 750/640, so the deploy user can run compose.
4. DNS: `A` record `api` → `148.230.102.186`.
5. nginx blocks added (in automatiese-ops too), then reload: `docker exec automatiese-nginx nginx -t && docker exec automatiese-nginx nginx -s reload`.
6. Certificate: `certbot certonly --webroot -w /var/www/certbot -d api.manansaipi.com`.
7. Deploy key + `/usr/local/bin/portfolio-deploy` installed, secrets added (above).
8. Frontend (Vercel): `VITE_API_URL=https://api.manansaipi.com`, then redeploy.
