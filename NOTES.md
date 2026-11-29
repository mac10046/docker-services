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
| MariaDB (latest, MySQL-compatible) | 3306 | shared-mysql      | `mysql`    |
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

### MySQL (MariaDB)
```bash
docker exec -it shared-mysql mariadb -uroot -p -e "CREATE DATABASE mydb;"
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

### General

```bash
# Check status of all running containers
docker compose --profile all ps

# Inspect the shared network
docker network inspect local-sls
```

### Qdrant

Qdrant has no interactive CLI shell like psql or redis-cli. You interact with it
via its REST API (curl) or the Qdrant Web UI at http://localhost:6333/dashboard.

```bash
# Start Qdrant only
docker compose --profile qdrant up -d

# Start Qdrant + PostgreSQL together (each runs as a separate container)
docker compose --profile qdrant --profile postgres up -d

# Check which containers are running
docker compose --profile qdrant --profile postgres ps

# Stop Qdrant only (data preserved)
docker compose --profile qdrant down

# Stop Qdrant + PostgreSQL together
docker compose --profile qdrant --profile postgres down

# Stop Qdrant and DELETE its data
docker compose --profile qdrant down -v

# View Qdrant logs (live follow)
docker compose --profile qdrant logs -f qdrant

# Open a shell inside the Qdrant container (for debugging)
docker exec -it shared-qdrant sh

# Health check
curl http://localhost:6333/healthz

# List all collections
curl http://localhost:6333/collections

# Get info about a specific collection
curl http://localhost:6333/collections/{collection_name}

# Create a collection
curl -X PUT http://localhost:6333/collections/{collection_name} \
  -H "Content-Type: application/json" \
  -d '{"vectors": {"size": 384, "distance": "Cosine"}}'

# Delete a collection
curl -X DELETE http://localhost:6333/collections/{collection_name}

# Get cluster info
curl http://localhost:6333/cluster
```

### PostgreSQL

```bash
# Start PostgreSQL only
docker compose --profile postgres up -d

# Stop PostgreSQL (data preserved)
docker compose --profile postgres down

# View logs
docker compose --profile all logs -f postgres

# PostgreSQL interactive shell
docker exec -it shared-postgres psql -U root

# List databases
docker exec -it shared-postgres psql -U root -l

# Create a database
docker exec -it shared-postgres createdb -U root mydb
```

### MySQL (MariaDB)

```bash
# Start MySQL (MariaDB) only
docker compose --profile mysql up -d

# Stop MySQL (MariaDB) fast (container and data preserved)
docker compose --profile mysql stop

# View logs
docker compose --profile all logs -f mysql

# MariaDB/MySQL interactive shell (use password from .env)
docker exec -it shared-mysql mariadb -uroot -p

# List databases
docker exec -it shared-mysql mariadb -uroot -p -e "SHOW DATABASES;"
```

### Redis

```bash
# Start Redis only (includes Redis HTTP)
docker compose --profile redis up -d

# Stop Redis (data preserved)
docker compose --profile redis down

# View logs
docker compose --profile all logs -f redis

# Redis interactive CLI
docker exec -it shared-redis redis-cli
```

### Running Multiple Services Together

Each service runs as its own container with its own CLI/interface.
When you start multiple profiles, you get separate containers — not a merged one.

```bash
# Start Qdrant + PostgreSQL
docker compose --profile qdrant --profile postgres up -d
# -> shared-qdrant (curl / REST API)
# -> shared-postgres (psql shell)

# Start Qdrant + PostgreSQL + Redis
docker compose --profile qdrant --profile postgres --profile redis up -d

# Stop specific combo
docker compose --profile qdrant --profile postgres down

# Start everything
docker compose --profile all up -d

# Stop everything (data preserved)
docker compose --profile all down
```

## One-Click Scripts

Scripts are in `scripts/` with platform-specific subfolders:

```
scripts/
├── linux/          # .sh files — chmod +x then run
└── windows/        # .bat files — double-click from Explorer
```

**First-time setup on Linux/macOS:**
```bash
chmod +x scripts/linux/*.sh
```

| Script                         | What it does                       |
|--------------------------------|------------------------------------|
| `start-postgres`               | Start PostgreSQL                   |
| `stop-postgres`                | Stop PostgreSQL                    |
| `start-mysql`                  | Start MySQL                        |
| `stop-mysql`                   | Stop MySQL                         |
| `start-redis`                  | Start Redis + Redis HTTP           |
| `stop-redis`                   | Stop Redis + Redis HTTP            |
| `start-qdrant`                 | Start Qdrant                       |
| `stop-qdrant`                  | Stop Qdrant                        |
| `start-qdrant-postgres`        | Start Qdrant + PostgreSQL together |
| `stop-qdrant-postgres`         | Stop Qdrant + PostgreSQL together  |
| `start-all`                    | Start all services                 |
| `stop-all`                     | Stop all services                  |
| `status`                       | Show running containers            |

**Usage:**
```bash
# Linux / macOS
./scripts/linux/start-qdrant.sh
./scripts/linux/start-qdrant-postgres.sh
./scripts/linux/status.sh

# Windows (double-click or from terminal)
scripts\windows\start-qdrant.bat
```

All scripts auto-resolve to the project root, so they work from any location.

## Credentials

Stored in `.env` — change them there if needed.
- **PostgreSQL**: user and password in `.env`
- **MySQL**: root password in `.env`
- **Redis**: no auth
- **Qdrant**: no auth (API key can be set via `QDRANT__SERVICE__API_KEY` env var)
