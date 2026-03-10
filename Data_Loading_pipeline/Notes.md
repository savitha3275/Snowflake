Architecture Document:

# StreamPulse Secure Loading Architecture

## Architecture Overview
Data is ingested directly into Snowflake internal tables (RAW, STAGING, CURATED) using secure role-based loading procedures.

Pipeline Flow:
RAW → STAGING → CURATED

## Security Controls
1. RBAC access control (ETL_SERVICE, DATA_ENGINEER, DATA_ANALYST, MONITOR_SERVICE)
2. Stage access not required (internal tables)
3. Audit logging on all load operations
4. Quality validation checks after each load
5. Procedure execution restricted to authorized roles

## Pipeline Components

| Component        | Type             | Role         | Schedule         |
|-----------------|-----------------|--------------|----------------|
| load_events()    | Stored Procedure | ETL_SERVICE  | Hourly          |
| load_payments()  | Stored Procedure | ETL_SERVICE  | Hourly          |
| load_catalog()   | Stored Procedure | ETL_SERVICE  | Hourly          |
| run_quality_checks() | Procedure     | MONITOR_SERVICE | After load  |

## Error Handling
- Events tolerate bad rows (for learning / lab purpose)  
- Payments enforce strict validation in production (ON_ERROR=ABORT)  
- Errors logged in `streampulse_prod.audit.load_log`  

## Monitoring Queries
Check last loads:

```sql
SELECT *
FROM streampulse_prod.audit.load_log
ORDER BY started_at DESC;