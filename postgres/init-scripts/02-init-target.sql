-- ============================================
-- Initialize Target Database (Data Warehouse)
-- PostgreSQL 15 Compatible
-- ============================================

\c tpcc_target;

-- Create data warehouse schema
CREATE SCHEMA IF NOT EXISTS dw;

-- Grant privileges
GRANT ALL PRIVILEGES ON DATABASE tpcc_target TO etl_user;
GRANT ALL PRIVILEGES ON SCHEMA dw TO etl_user;

-- ===== Fact Table: Orders =====
CREATE TABLE IF NOT EXISTS dw.fact_orders (
    order_key BIGSERIAL PRIMARY KEY,
    order_id INTEGER NOT NULL,
    customer_id INTEGER NOT NULL,
    district_id INTEGER NOT NULL,
    warehouse_id INTEGER NOT NULL,
    
    -- Order details
    entry_date TIMESTAMP NOT NULL,
    carrier_id INTEGER,
    order_line_count INTEGER NOT NULL,
    all_local INTEGER NOT NULL,
    
    -- Metrics
    total_amount DECIMAL(12, 2) NOT NULL,
    total_items INTEGER NOT NULL,
    
    -- Time dimensions
    order_year INTEGER NOT NULL,
    order_month INTEGER NOT NULL,
    order_day INTEGER NOT NULL,
    order_hour INTEGER NOT NULL,
    
    -- ETL metadata
    etl_load_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    etl_tool VARCHAR(50),
    etl_run_id INTEGER
);

-- ===== Dimension Table: Customer =====
CREATE TABLE IF NOT EXISTS dw.dim_customer (
    customer_key BIGSERIAL PRIMARY KEY,
    customer_id INTEGER NOT NULL,
    district_id INTEGER NOT NULL,
    warehouse_id INTEGER NOT NULL,
    
    -- Customer info
    first_name VARCHAR(16),
    middle_name VARCHAR(2),
    last_name VARCHAR(16),
    
    -- Contact info
    street_1 VARCHAR(20),
    street_2 VARCHAR(20),
    city VARCHAR(20),
    state VARCHAR(2),
    zip VARCHAR(9),
    phone VARCHAR(16),
    
    -- Account info
    since_date TIMESTAMP,
    credit_status VARCHAR(2),
    credit_limit DECIMAL(12, 2),
    discount DECIMAL(4, 4),
    balance DECIMAL(12, 2),
    ytd_payment DECIMAL(12, 2),
    payment_count INTEGER,
    delivery_count INTEGER,
    
    -- Warehouse info
    warehouse_name VARCHAR(10),
    warehouse_street_1 VARCHAR(20),
    warehouse_street_2 VARCHAR(20),
    warehouse_city VARCHAR(20),
    warehouse_state VARCHAR(2),
    warehouse_zip VARCHAR(9),
    
    -- ETL metadata
    etl_load_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    etl_tool VARCHAR(50),
    etl_run_id INTEGER,
    
    -- Natural key constraint
    UNIQUE(customer_id, district_id, warehouse_id)
);

-- ===== PostgreSQL 15: Use BRIN indexes for time-series data =====
-- BRIN indexes are more efficient for large tables with natural ordering

-- Fact table indexes
CREATE INDEX idx_fact_orders_customer ON dw.fact_orders(customer_id, district_id, warehouse_id);

-- PostgreSQL 15: BRIN index for timestamp (efficient for time-series)
CREATE INDEX idx_fact_orders_date_brin ON dw.fact_orders USING BRIN(entry_date);
CREATE INDEX idx_fact_orders_year_month ON dw.fact_orders(order_year, order_month);
CREATE INDEX idx_fact_orders_etl ON dw.fact_orders(etl_tool, etl_run_id);

-- Dimension table indexes
CREATE INDEX idx_dim_customer_id ON dw.dim_customer(customer_id);
CREATE INDEX idx_dim_customer_warehouse ON dw.dim_customer(warehouse_id);
CREATE INDEX idx_dim_customer_credit ON dw.dim_customer(credit_status);

-- ===== PostgreSQL 15: Partitioning for fact table (optional, untuk large scale) =====
-- Uncomment jika ingin partition by year
/*
ALTER TABLE dw.fact_orders RENAME TO fact_orders_old;

CREATE TABLE dw.fact_orders (
    order_key BIGSERIAL,
    order_id INTEGER NOT NULL,
    customer_id INTEGER NOT NULL,
    district_id INTEGER NOT NULL,
    warehouse_id INTEGER NOT NULL,
    entry_date TIMESTAMP NOT NULL,
    carrier_id INTEGER,
    order_line_count INTEGER NOT NULL,
    all_local INTEGER NOT NULL,
    total_amount DECIMAL(12, 2) NOT NULL,
    total_items INTEGER NOT NULL,
    order_year INTEGER NOT NULL,
    order_month INTEGER NOT NULL,
    order_day INTEGER NOT NULL,
    order_hour INTEGER NOT NULL,
    etl_load_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    etl_tool VARCHAR(50),
    etl_run_id INTEGER
) PARTITION BY RANGE (order_year);

CREATE TABLE dw.fact_orders_2023 PARTITION OF dw.fact_orders
    FOR VALUES FROM (2023) TO (2024);

CREATE TABLE dw.fact_orders_2024 PARTITION OF dw.fact_orders
    FOR VALUES FROM (2024) TO (2025);

CREATE TABLE dw.fact_orders_2025 PARTITION OF dw.fact_orders
    FOR VALUES FROM (2025) TO (2026);
*/

-- ===== Views for Analysis =====

-- View: Monthly order summary
CREATE OR REPLACE VIEW dw.v_monthly_order_summary AS
SELECT 
    order_year,
    order_month,
    COUNT(*) as order_count,
    SUM(total_amount) as total_revenue,
    AVG(total_amount) as avg_order_value,
    SUM(total_items) as total_items_sold
FROM dw.fact_orders
GROUP BY order_year, order_month
ORDER BY order_year, order_month;

-- View: Customer segmentation
CREATE OR REPLACE VIEW dw.v_customer_segmentation AS
SELECT 
    credit_status,
    COUNT(*) as customer_count,
    AVG(balance) as avg_balance,
    AVG(ytd_payment) as avg_ytd_payment,
    AVG(payment_count) as avg_payment_count
FROM dw.dim_customer
GROUP BY credit_status;

-- Grant access to views
GRANT SELECT ON dw.v_monthly_order_summary TO etl_user;
GRANT SELECT ON dw.v_customer_segmentation TO etl_user;

-- Grant usage on sequences (PostgreSQL 15 requirement)
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA dw TO etl_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA dw GRANT USAGE, SELECT ON SEQUENCES TO etl_user;

-- Enable parallel query for these views (PostgreSQL 15 optimization)
ALTER VIEW dw.v_monthly_order_summary SET (parallel_workers = 4);
ALTER VIEW dw.v_customer_segmentation SET (parallel_workers = 4);

-- Log initialization
DO $$
BEGIN
    RAISE NOTICE 'Target data warehouse initialized successfully for PostgreSQL 15';
    RAISE NOTICE 'Created tables: dw.fact_orders, dw.dim_customer';
    RAISE NOTICE 'Created views: dw.v_monthly_order_summary, dw.v_customer_segmentation';
    RAISE NOTICE 'BRIN indexes enabled for time-series data optimization';
END $$;
