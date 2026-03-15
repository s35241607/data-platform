-- ============================================================
-- PostgreSQL OLAP: Schemas & Users
-- ============================================================

-- ─── Create dbt user ─────────────────────────────────────────
DO $$
BEGIN
  IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'dbt') THEN
    CREATE ROLE dbt WITH LOGIN PASSWORD 'dbt_password';
  END IF;
END
$$;

-- ─── Schema: erp ─────────────────────────────────────────────
-- Logical replication target: mirrors erp schema from OLTP.
-- Tables here receive live CDC data via PostgreSQL subscription.
CREATE SCHEMA IF NOT EXISTS erp;

-- ─── Schema: staging ─────────────────────────────────────────
-- dbt staging models (stg_*)
CREATE SCHEMA IF NOT EXISTS staging;

-- ─── Schema: intermediate ────────────────────────────────────
-- dbt intermediate models (int_*)
CREATE SCHEMA IF NOT EXISTS intermediate;

-- ─── Schema: dwh ─────────────────────────────────────────────
-- Kimball star schema: dimensions & facts
CREATE SCHEMA IF NOT EXISTS dwh;

-- ─── Grant permissions to dbt user ───────────────────────────
GRANT USAGE ON SCHEMA erp TO dbt;
GRANT SELECT ON ALL TABLES IN SCHEMA erp TO dbt;
ALTER DEFAULT PRIVILEGES IN SCHEMA erp GRANT SELECT ON TABLES TO dbt;

GRANT ALL ON SCHEMA staging TO dbt;
GRANT ALL ON SCHEMA intermediate TO dbt;
GRANT ALL ON SCHEMA dwh TO dbt;
GRANT ALL ON DATABASE dwh TO dbt;

ALTER DEFAULT PRIVILEGES IN SCHEMA staging GRANT ALL ON TABLES TO dbt;
ALTER DEFAULT PRIVILEGES IN SCHEMA intermediate GRANT ALL ON TABLES TO dbt;
ALTER DEFAULT PRIVILEGES IN SCHEMA dwh GRANT ALL ON TABLES TO dbt;
