I containerized ETL, dbt, and orchestration using Docker and Compose. I optimized images using slim base images and multi-stage builds, ensured security with non-root users and environment variables, and orchestrated dependencies so pipeline → dbt → tests run sequentially. This ensures reproducibility and eliminates ‘works on my machine’ issues.

dockerfile - single stage
slim → smaller image
requirements first → faster rebuilds
non-root → security

multistage_dockerfile -
Multi-stage removes build tools → smaller + secure image

.dockerignore -
reduces build size
avoids leaking secrets

Commands -
# Build
docker build -t streampulse-pipeline:1.0 -f docker/pipeline/Dockerfile .

# Run with env
docker run --env-file .env streampulse-pipeline:1.0

# Debug shell
docker run -it --env-file .env streampulse-pipeline:1.0 /bin/bash

# Image size
docker images

# Layers
docker history streampulse-pipeline:1.0

# Compare sizes
docker images | grep streampulse

QandA -
Q: Why copy requirements.txt first?
👉 Cache optimization — avoids reinstalling dependencies every build

Q: python:3.11 vs slim?
👉 full = large (~900MB), slim = lightweight (~100–200MB)

Q: Non-root?
👉 USER appuser → prevents privilege escalation

# Build all
docker-compose build

# Run full pipeline
docker-compose up

# Only dbt
docker-compose run dbt-run

# Docs server
docker-compose up -d dbt-docs

# Logs
docker-compose logs -f

# Rebuild one service
docker-compose build dbt-run

# Cleanup
docker-compose down -v --rmi all

# Security Audit:

| Check                       | Status | Fix              |
| --------------------------- | ------ | ---------------- |
| No secrets in Dockerfile    | ✅      | Use .env         |
| Non-root user               | ✅      | USER appuser     |
| .dockerignore excludes .env | ✅      | add it           |
| .gitignore excludes .env    | ✅      | add it           |
| Base image pinned           | ✅      | python:3.11-slim |
| No unnecessary packages     | ✅      | minimal install  |
| profiles.yml mounted        | ✅      | not copied       |
| Multi-stage                 | ✅      | used             |


Optimization Report:
| Image    | Single | Multi  | Savings |
| -------- | ------ | ------ | ------- |
| Pipeline | ~350MB | ~150MB | ~55%    |
| dbt      | ~400MB | ~180MB | ~50%    |

Techniques:
| Technique          | Impact              |
| ------------------ | ------------------- |
| slim image         | huge size reduction |
| multi-stage        | removes build deps  |
| .dockerignore      | faster builds       |
| pip --no-cache-dir | smaller image       |
| combined RUN       | fewer layers        |
| non-root           | security            |
