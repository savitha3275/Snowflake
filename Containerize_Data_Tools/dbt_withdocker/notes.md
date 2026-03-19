dbt:
This is a data transformation project

staging → raw cleanup
intermediate → logic layer
marts → business tables
tests → validation
macros → reusable SQL


# “dbt structures transformations in layers for maintainability and testing.”

# profiles.yml NOT copied ❌ (security)
profiles.yml

Uses env vars → secure
account: "{{ env_var('SNOWFLAKE_ACCOUNT') }}"
Secrets are injected at runtime, not baked into images

# dbt Commands
# Full refresh
docker run --env-file .env dbt-image run --full-refresh

# Incremental
docker run --env-file .env dbt-image run

# Tests
docker run --env-file .env dbt-image test

# Docs
docker run -p 8080:8080 dbt-image docs serve

# Specific model
docker run dbt-image run --select model_name+

# Debug
docker run dbt-image debug

