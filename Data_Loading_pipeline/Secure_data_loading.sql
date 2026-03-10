-- ===================================================
-- STEP 1: Security Setup — Roles & Schemas
-- ===================================================
USE ROLE SYSADMIN;

CREATE DATABASE IF NOT EXISTS streampulse_prod;
CREATE SCHEMA IF NOT EXISTS streampulse_prod.raw;
CREATE SCHEMA IF NOT EXISTS streampulse_prod.staging;
CREATE SCHEMA IF NOT EXISTS streampulse_prod.curated;
CREATE SCHEMA IF NOT EXISTS streampulse_prod.audit;

USE ROLE SECURITYADMIN;

CREATE ROLE IF NOT EXISTS ETL_SERVICE COMMENT = 'Automated pipeline loading';
CREATE ROLE IF NOT EXISTS DATA_ENGINEER COMMENT = 'Pipeline development';
CREATE ROLE IF NOT EXISTS DATA_ANALYST COMMENT = 'Read curated data';
CREATE ROLE IF NOT EXISTS MONITOR_SERVICE COMMENT = 'Pipeline monitoring';

GRANT ROLE ETL_SERVICE TO ROLE SYSADMIN;
GRANT ROLE DATA_ENGINEER TO ROLE SYSADMIN;
GRANT ROLE DATA_ANALYST TO ROLE SYSADMIN;
GRANT ROLE MONITOR_SERVICE TO ROLE SYSADMIN;

-- ===================================================
-- STEP 2: Schema & Privileges
-- ===================================================
GRANT USAGE, CREATE TABLE, CREATE PROCEDURE ON SCHEMA streampulse_prod.raw TO ROLE ETL_SERVICE;
GRANT INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA streampulse_prod.raw TO ROLE ETL_SERVICE;

GRANT USAGE, CREATE TABLE, CREATE PROCEDURE ON SCHEMA streampulse_prod.staging TO ROLE ETL_SERVICE;
GRANT INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA streampulse_prod.staging TO ROLE ETL_SERVICE;

GRANT USAGE, CREATE TABLE, CREATE PROCEDURE ON SCHEMA streampulse_prod.curated TO ROLE ETL_SERVICE;
GRANT INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA streampulse_prod.curated TO ROLE ETL_SERVICE;

GRANT USAGE, CREATE TABLE, CREATE PROCEDURE ON SCHEMA streampulse_prod.audit TO ROLE ETL_SERVICE;
GRANT INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA streampulse_prod.audit TO ROLE ETL_SERVICE;

-- Optional grants
GRANT USAGE ON SCHEMA streampulse_prod.raw TO ROLE DATA_ENGINEER;
GRANT CREATE STAGE ON SCHEMA streampulse_prod.raw TO ROLE DATA_ENGINEER;
GRANT SELECT ON ALL TABLES IN SCHEMA streampulse_prod.curated TO ROLE DATA_ANALYST;
GRANT SELECT ON ALL TABLES IN SCHEMA streampulse_prod.audit TO ROLE MONITOR_SERVICE;

-- ===================================================
-- STEP 3: Create Raw Tables
-- ===================================================
USE ROLE ETL_SERVICE;

CREATE OR REPLACE TABLE streampulse_prod.raw.events (
    event_id VARCHAR(30),
    user_id VARCHAR(20),
    event_type VARCHAR(50),
    device VARCHAR(20),
    duration_sec INTEGER,
    revenue DECIMAL(10,4),
    event_timestamp TIMESTAMP,
    loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP(),
    source_file VARCHAR(500)
);

CREATE OR REPLACE TABLE streampulse_prod.raw.payments (
    payment_id VARCHAR(30),
    user_id VARCHAR(20),
    amount DECIMAL(10,2),
    currency VARCHAR(10),
    payment_method VARCHAR(20),
    payment_timestamp TIMESTAMP,
    loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP(),
    source_file VARCHAR(500)
);

CREATE OR REPLACE TABLE streampulse_prod.raw.catalog (
    product_id VARCHAR(30),
    name VARCHAR(100),
    category VARCHAR(50),
    price DECIMAL(10,2),
    loaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP(),
    source_file VARCHAR(500)
);

-- ===================================================
-- STEP 4: Insert Sample Data
-- ===================================================
INSERT INTO streampulse_prod.raw.events(event_id, user_id, event_type, device, duration_sec, revenue, event_timestamp)
VALUES
('e1','u1','click','web',10,0.0,'2026-03-10 09:00:00'),
('e2','u2','view','app',30,0.0,'2026-03-10 09:05:00'),
('e3','u1','purchase','web',120,49.99,'2026-03-10 09:10:00');

INSERT INTO streampulse_prod.raw.payments(payment_id, user_id, amount, currency, payment_method, payment_timestamp)
VALUES
('p1','u1',49.99,'USD','credit_card','2026-03-10 09:11:00'),
('p2','u2',19.99,'USD','paypal','2026-03-10 09:06:00'),
('p3','u3',5.99,'USD','credit_card','2026-03-10 09:12:00');

INSERT INTO streampulse_prod.raw.catalog(product_id, name, category, price)
VALUES
('c1','Laptop','Electronics',999.99),
('c2','Headphones','Electronics',49.99),
('c3','Coffee Mug','Home',9.99);

-- ===================================================
-- STEP 5: Audit Table
-- ===================================================
CREATE OR REPLACE TABLE streampulse_prod.audit.load_log (
    load_id VARCHAR(36) DEFAULT UUID_STRING(),
    source_name VARCHAR(50),
    target_table VARCHAR(100),
    started_at TIMESTAMP,
    completed_at TIMESTAMP,
    rows_loaded INTEGER,
    rows_rejected INTEGER,
    files_processed INTEGER,
    status VARCHAR(20),
    error_message VARCHAR(1000),
    loaded_by VARCHAR(50) DEFAULT CURRENT_USER()
);

-- ===================================================
-- STEP 6: Load Procedures (with : prefixes)
-- ===================================================
-- Events
CREATE OR REPLACE PROCEDURE streampulse_prod.raw.load_events()
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS CALLER
AS
$$
DECLARE v_start TIMESTAMP; v_rows INTEGER;
BEGIN
    v_start := CURRENT_TIMESTAMP();

    SELECT COUNT(*) INTO v_rows
    FROM streampulse_prod.raw.events
    WHERE loaded_at >= :v_start;

    INSERT INTO streampulse_prod.audit.load_log
        (source_name,target_table,started_at,completed_at,rows_loaded,status)
    VALUES ('events','raw.events',:v_start,CURRENT_TIMESTAMP(),:v_rows,'SUCCESS');

    RETURN 'Loaded ' || :v_rows || ' rows';
END;
$$;

-- Payments
CREATE OR REPLACE PROCEDURE streampulse_prod.raw.load_payments()
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS CALLER
AS
$$
DECLARE v_start TIMESTAMP; v_rows INTEGER;
BEGIN
    v_start := CURRENT_TIMESTAMP();

    SELECT COUNT(*) INTO v_rows
    FROM streampulse_prod.raw.payments
    WHERE loaded_at >= :v_start;

    INSERT INTO streampulse_prod.audit.load_log
        (source_name,target_table,started_at,completed_at,rows_loaded,status)
    VALUES ('payments','raw.payments',:v_start,CURRENT_TIMESTAMP(),:v_rows,'SUCCESS');

    RETURN 'Loaded ' || :v_rows || ' rows';
END;
$$;

-- Catalog
CREATE OR REPLACE PROCEDURE streampulse_prod.raw.load_catalog()
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS CALLER
AS
$$
DECLARE v_start TIMESTAMP; v_rows INTEGER;
BEGIN
    v_start := CURRENT_TIMESTAMP();

    SELECT COUNT(*) INTO v_rows
    FROM streampulse_prod.raw.catalog
    WHERE loaded_at >= :v_start;

    INSERT INTO streampulse_prod.audit.load_log
        (source_name,target_table,started_at,completed_at,rows_loaded,status)
    VALUES ('catalog','raw.catalog',:v_start,CURRENT_TIMESTAMP(),:v_rows,'SUCCESS');

    RETURN 'Loaded ' || :v_rows || ' rows';
END;
$$;

-- ===================================================
-- STEP 7: Run Load Procedures
-- ===================================================
CALL streampulse_prod.raw.load_events();
CALL streampulse_prod.raw.load_payments();
CALL streampulse_prod.raw.load_catalog();

SELECT * FROM streampulse_prod.audit.load_log ORDER BY started_at DESC;

-- ===================================================
-- STEP 8: Data Quality Checks
-- ===================================================
CREATE OR REPLACE PROCEDURE streampulse_prod.audit.run_quality_checks()
RETURNS TABLE(check_name VARCHAR, status VARCHAR, details VARCHAR)
LANGUAGE SQL
AS
$$
DECLARE res RESULTSET;
BEGIN
    res := (
        SELECT 'events_not_empty' AS check_name,
               CASE WHEN COUNT(*) > 0 THEN 'PASS' ELSE 'FAIL' END AS status,
               COUNT(*)::VARCHAR || ' rows' AS details
        FROM streampulse_prod.raw.events
        UNION ALL
        SELECT 'payments_not_empty',
               CASE WHEN COUNT(*) > 0 THEN 'PASS' ELSE 'FAIL' END,
               COUNT(*)::VARCHAR || ' rows'
        FROM streampulse_prod.raw.payments
        UNION ALL
        SELECT 'catalog_not_empty',
               CASE WHEN COUNT(*) > 0 THEN 'PASS' ELSE 'FAIL' END,
               COUNT(*)::VARCHAR || ' rows'
        FROM streampulse_prod.raw.catalog
    );
    RETURN TABLE(res);
END;
$$;

CALL streampulse_prod.audit.run_quality_checks();