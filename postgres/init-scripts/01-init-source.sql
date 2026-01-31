-- ============================================
-- Initialize Source Database (TPC-C OLTP)
-- ============================================

\c tpcc_source;

-- Create schema for TPC-C tables (akan di-populate oleh BenchBase)
CREATE SCHEMA IF NOT EXISTS public;

-- Grant privileges
GRANT ALL PRIVILEGES ON DATABASE tpcc_source TO etl_user;
GRANT ALL PRIVILEGES ON SCHEMA public TO etl_user;

-- Extensions
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;

-- Log initialization
DO $$
BEGIN
    RAISE NOTICE 'Source database initialized successfully';
END $$;


