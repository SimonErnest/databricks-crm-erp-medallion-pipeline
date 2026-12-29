-- ============================================================================
-- Step 2: Silver Layer (Deduplication & Tiered Entity Resolution)
-- Purpose: Deduplicate CRM records using ROW_NUMBER(), resolve CRM and ERP
--          customer identities across deterministic and normalized tiers,
--          and populate clean Star Schema tables in workspace.silver.
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS workspace.silver;

-- 1. Build unified silver.dim_customer
CREATE OR REPLACE TABLE workspace.silver.dim_customer AS
WITH dedup_crm AS (
    SELECT 
        crm_account_id,
        account_name AS raw_crm_name,
        TRIM(REGEXP_REPLACE(
            REGEXP_REPLACE(LOWER(account_name), '[^a-z0-9 ]', ''),
            '\\b(ltd|limited|llc|inc|corp|company|co)\\b', ''
        )) AS norm_name,
        LOWER(TRIM(tax_id)) AS norm_tax_id,
        LOWER(TRIM(primary_email)) AS norm_email,
        TRIM(postal_code) AS norm_zip,
        created_date,
        -- Keep only the newest record per crm_account_id
        ROW_NUMBER() OVER (PARTITION BY crm_account_id ORDER BY updated_at DESC) AS rn
    FROM workspace.bronze.crm_accounts
),

clean_crm AS (
    SELECT * FROM dedup_crm WHERE rn = 1
),

clean_erp AS (
    SELECT 
        erp_customer_id,
        customer_name AS raw_erp_name,
        TRIM(REGEXP_REPLACE(
            REGEXP_REPLACE(LOWER(customer_name), '[^a-z0-9 ]', ''),
            '\\b(ltd|limited|llc|inc|corp|company|co)\\b', ''
        )) AS norm_name,
        LOWER(TRIM(tax_id)) AS norm_tax_id,
        LOWER(TRIM(billing_email)) AS norm_email,
        TRIM(postal_code) AS norm_zip,
        region
    FROM workspace.bronze.erp_customers
),

matched AS (
    SELECT 
        COALESCE(c.crm_account_id, 'UNMATCHED') AS crm_account_id,
        COALESCE(e.erp_customer_id, 'UNMATCHED') AS erp_customer_id,
        COALESCE(e.raw_erp_name, c.raw_crm_name) AS master_customer_name,
        COALESCE(e.region, 'Unassigned') AS region,
        c.created_date AS acquisition_date,
        CASE 
            WHEN c.norm_tax_id IS NOT NULL AND c.norm_tax_id = e.norm_tax_id THEN 'Tier 1: Tax ID'
            WHEN c.norm_email IS NOT NULL AND c.norm_email = e.norm_email THEN 'Tier 2: Email'
            WHEN c.norm_name = e.norm_name AND c.norm_zip = e.norm_zip THEN 'Tier 3: Name + Zip'
            ELSE 'Unmatched (CRM Prospect)'
        END AS match_method
    FROM clean_crm c
    FULL OUTER JOIN clean_erp e
        ON (c.norm_tax_id IS NOT NULL AND c.norm_tax_id = e.norm_tax_id)
        OR (c.norm_email IS NOT NULL AND c.norm_email = e.norm_email)
        OR (c.norm_name = e.norm_name AND c.norm_zip = e.norm_zip)
)

SELECT 
    SHA2(CONCAT_WS('|', crm_account_id, erp_customer_id), 256) AS customer_key,
    crm_account_id,
    erp_customer_id,
    master_customer_name,
    region,
    acquisition_date,
    match_method
FROM matched;

-- 2. Clean Silver Fact Tables
CREATE OR REPLACE TABLE workspace.silver.fact_crm_opportunities AS
SELECT opp_id, crm_account_id, close_date, stage, marketing_spend
FROM workspace.bronze.crm_opportunities;

CREATE OR REPLACE TABLE workspace.silver.fact_erp_sales AS
SELECT invoice_id, erp_customer_id, invoice_date, revenue, cogs, open_ar_balance
FROM workspace.bronze.erp_invoices;

-- Validation check
SELECT master_customer_name, crm_account_id, erp_customer_id, region, match_method
FROM workspace.silver.dim_customer;
