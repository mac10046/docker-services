# Shared Docker Services

Shared PostgreSQL, MySQL, and Redis containers for all local projects.
All services join a common Docker network called `local-sls`.

## Quick Start

```bash
cd D:\projects\docker-services

# Start ALL services
docker compose --profile all up -d

# Start only PostgreSQL
docker compose --profile postgres up -d

# Start only MySQL
docker compose --profile mysql up -d

# Start only Redis (includes Redis HTTP)
docker compose --profile redis up -d

# Start only Qdrant
docker compose --profile qdrant up -d

# Start PostgreSQL + Qdrant
docker compose --profile postgres --profile qdrant up -d

# Start PostgreSQL + Redis (multiple profiles)
docker compose --profile postgres --profile redis up -d

# Stop all running services (data is preserved)
docker compose --profile all down

# Stop only a specific profile
docker compose --profile mysql down

# Stop and DELETE all data
docker compose --profile all down -v
```

## Services

| Service       | Port | Container Name    | Profile    |
|---------------|------|-------------------|------------|
| PostgreSQL 17 | 5432 | shared-postgres   | `postgres` |
| MySQL 8.4     | 3306 | shared-mysql      | `mysql`    |
| Redis 7       | 6379 | shared-redis      | `redis`    |
| Redis HTTP    | 8079 | shared-redis-http | `redis`    |
| Qdrant        | 6333 (REST), 6334 (gRPC) | shared-qdrant | `qdrant` |

Network: `local-sls` (accessible from host and other Docker containers on the same network)

## Connecting Other Docker Projects

Any other docker-compose project can join the `local-sls` network:

```yaml
# In your project's docker-compose.yml
networks:
  local-sls:
    external: true

services:
  app:
    networks:
      - local-sls
    environment:
      # Use container names as hostnames within the network
      DATABASE_URL: postgresql://postgres:postgres@shared-postgres:5432/mydb
      REDIS_URL: redis://shared-redis:6379
```

## Connection Strings

### From host machine (localhost)
```
postgresql://<POSTGRES_USER>:<POSTGRES_PASSWORD>@localhost:5432/<database>
mysql://root:<MYSQL_ROOT_PASSWORD>@localhost:3306/<database>
redis://localhost:6379
http://localhost:8079   # Redis HTTP
http://localhost:6333   # Qdrant REST API
localhost:6334          # Qdrant gRPC
```

### From other Docker containers on `local-sls` network
```
postgresql://<POSTGRES_USER>:<POSTGRES_PASSWORD>@shared-postgres:5432/<database>
mysql://root:<MYSQL_ROOT_PASSWORD>@shared-mysql:3306/<database>
redis://shared-redis:6379
http://shared-redis-http:80   # Redis HTTP
http://shared-qdrant:6333     # Qdrant REST API
shared-qdrant:6334            # Qdrant gRPC
```

(See `.env` for actual credentials)

## Creating Databases

### PostgreSQL
```bash
docker exec -it shared-postgres createdb -U root mydb
```

### MySQL
```bash
docker exec -it shared-mysql mysql -uroot -p -e "CREATE DATABASE mydb;"
```

## Per-Project Setup

### inbox-zero

**Option A: Run app via Docker (using `sls-local-start.yml`)**

1. Start shared postgres + redis:
   ```bash
   cd D:\projects\docker-services
   docker compose --profile postgres --profile redis up -d
   ```

2. Create the database (first time only):
   ```bash
   docker exec -it shared-postgres createdb -U root inboxzero
   ```

3. Set POSTGRES_PASSWORD in `docker/.env.sls-local` (must match docker-services `.env`)

4. Start inbox-zero:
   ```bash
   cd D:\projects\inbox-zero
   docker compose --env-file docker/.env.sls-local -f docker/sls-local-start.yml up -d
   ```

5. Stop:
   ```bash
   docker compose --env-file docker/.env.sls-local -f docker/sls-local-start.yml down
   ```

**Option B: Run app locally with `pnpm dev` (no app container)**

1. Start shared postgres + redis (same as above)

2. Set these in `apps/web/.env`:
   ```
   DATABASE_URL="postgresql://root:<POSTGRES_PASSWORD>@localhost:5432/inboxzero?schema=public"
   DIRECT_URL="postgresql://root:<POSTGRES_PASSWORD>@localhost:5432/inboxzero?schema=public"
   UPSTASH_REDIS_URL="http://localhost:8079"
   REDIS_URL="redis://localhost:6379"
   ```

3. Run migrations and start:
   ```bash
   cd D:\projects\inbox-zero
   pnpm prisma migrate deploy --schema=apps/web/prisma/schema.prisma
   pnpm dev
   ```

## Useful Commands

```bash
# Check status of all running containers
docker compose --profile all ps

# View logs
docker compose --profile all logs -f postgres
docker compose --profile all logs -f mysql
docker compose --profile all logs -f redis

# PostgreSQL shell
docker exec -it shared-postgres psql -U root

# MySQL shell (use password from .env)
docker exec -it shared-mysql mysql -uroot -p

# Redis CLI
docker exec -it shared-redis redis-cli

# Qdrant health check
curl http://localhost:6333/healthz

# Qdrant collections list
curl http://localhost:6333/collections

# List PostgreSQL databases
docker exec -it shared-postgres psql -U root -l

# List MySQL databases
docker exec -it shared-mysql mysql -uroot -p -e "SHOW DATABASES;"

# Inspect the shared network
docker network inspect local-sls
```

## Credentials

Stored in `.env` — change them there if needed.
- **PostgreSQL**: user and password in `.env`
- **MySQL**: root password in `.env`
- **Redis**: no auth
- **Qdrant**: no auth (API key can be set via `QDRANT__SERVICE__API_KEY` env var)
