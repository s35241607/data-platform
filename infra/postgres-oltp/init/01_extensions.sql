-- ============================================================
-- PostgreSQL OLTP: Extensions
-- ============================================================
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- Enable logical replication slot (required for native PostgreSQL CDC)
-- wal_level=logical must be set in postgresql.conf
