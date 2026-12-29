-- ============================================================================
-- Step 1: Bronze Layer (Raw CRM & ERP Ingestion)
-- Purpose: Ingest raw source tables into workspace.bronze, preserving raw
--          duplicates and naming variations across CRM and ERP systems.
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS workspace.bronze;

-- 1. Raw CRM Accounts (contains a duplicate record and informal names)
CREATE OR REPLACE TABLE workspace.bronze.crm_accounts AS
SELECT * FROM VALUES
    ('CRM_01', 'ABC Mini-Mart',   '12-3456789', 'buyer@abc.com',   '01001', DATE '2026-01-05', TIMESTAMP '2026-01-05 09:00:00'),
    ('CRM_01', 'ABC Mini-Mart',   '12-3456789', 'buyer@abc.com',   '01001', DATE '2026-01-05', TIMESTAMP '2026-01-10 14:30:00'),
    ('CRM_02', 'Fresh Foods Co.', '98-7654321', 'orders@fresh.com','02002', DATE '2026-01-12', TIMESTAMP '2026-01-12 11:00:00'),
    ('CRM_03', 'Corner Shop',     NULL,         'info@corner.com', '03003', DATE '2026-02-01', TIMESTAMP '2026-02-01 16:00:00')
AS t(crm_account_id, account_name, tax_id, primary_email, postal_code, created_date, updated_at);

-- 2. Raw CRM Opportunities (Marketing spend & closed deals)
CREATE OR REPLACE TABLE workspace.bronze.crm_opportunities AS
SELECT * FROM VALUES
    ('OPP_101', 'CRM_01', DATE '2026-01-15', 'Closed-Won', 300.00),
    ('OPP_102', 'CRM_02', DATE '2026-01-20', 'Closed-Won', 300.00),
    ('OPP_103', 'CRM_03', DATE '2026-02-10', 'Open',       200.00)
AS t(opp_id, crm_account_id, close_date, stage, marketing_spend);

-- 3. Raw ERP Customers (Legal entity names)
CREATE OR REPLACE TABLE workspace.bronze.erp_customers AS
SELECT * FROM VALUES
    ('ERP_901', 'ABC Retail Ltd',        '12-3456789', 'billing@abc.com',   '01001', 'North'),
    ('ERP_902', 'Fresh Foods Company',   NULL,         'orders@fresh.com',  '02002', 'South')
AS t(erp_customer_id, customer_name, tax_id, billing_email, postal_code, region);

-- 4. Raw ERP Invoices (Revenue, COGS, and unpaid AR)
CREATE OR REPLACE TABLE workspace.bronze.erp_invoices AS
SELECT * FROM VALUES
    ('INV_5001', 'ERP_901', DATE '2026-01-25', 10000.00, 7000.00, 2500.00),
    ('INV_5002', 'ERP_901', DATE '2026-02-28', 15000.00, 10500.00, 5000.00),
    ('INV_5003', 'ERP_902', DATE '2026-02-15', 20000.00, 14000.00, 4000.00)
AS t(invoice_id, erp_customer_id, invoice_date, revenue, cogs, open_ar_balance);

-- Validation check
SELECT * FROM workspace.bronze.crm_accounts;
