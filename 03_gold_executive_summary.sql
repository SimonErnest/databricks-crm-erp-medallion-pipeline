-- ============================================================================
-- Step 3: Gold Layer (Grain-Aligned CRM & ERP Summary)
-- Purpose: Pre-aggregate CRM opportunities and ERP invoices independently to
--          the (customer_key, quarter_start) grain inside CTEs before joining,
--          eliminating fan-out and double-counting across many-to-many facts.
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS workspace.gold;

CREATE OR REPLACE TABLE workspace.gold.customer_quarterly_summary AS
WITH crm_quarterly AS (
    SELECT 
        c.customer_key,
        DATE_TRUNC('quarter', o.close_date) AS quarter_start,
        SUM(COALESCE(o.marketing_spend, 0.00)) AS total_spend,
        COUNT(DISTINCT CASE WHEN o.stage = 'Closed-Won' THEN c.customer_key END) AS is_new_customer
    FROM workspace.silver.dim_customer c
    INNER JOIN workspace.silver.fact_crm_opportunities o 
        ON c.crm_account_id = o.crm_account_id
    GROUP BY 1, 2
),

erp_quarterly AS (
    SELECT 
        c.customer_key,
        DATE_TRUNC('quarter', s.invoice_date) AS quarter_start,
        SUM(COALESCE(s.revenue, 0.00)) AS total_revenue,
        SUM(COALESCE(s.cogs, 0.00)) AS total_cogs,
        SUM(COALESCE(s.open_ar_balance, 0.00)) AS ending_ar
    FROM workspace.silver.dim_customer c
    INNER JOIN workspace.silver.fact_erp_sales s 
        ON c.erp_customer_id = s.erp_customer_id
    GROUP BY 1, 2
)

SELECT 
    COALESCE(crm.customer_key, erp.customer_key) AS customer_key,
    COALESCE(crm.quarter_start, erp.quarter_start) AS quarter_start,
    COALESCE(crm.total_spend, 0.00) AS total_spend,
    COALESCE(crm.is_new_customer, 0) AS is_new_customer,
    COALESCE(erp.total_revenue, 0.00) AS total_revenue,
    COALESCE(erp.total_cogs, 0.00) AS total_cogs,
    COALESCE(erp.ending_ar, 0.00) AS ending_ar
FROM crm_quarterly crm
FULL OUTER JOIN erp_quarterly erp 
    ON crm.customer_key = erp.customer_key 
    AND crm.quarter_start = erp.quarter_start;

-- Validation check
SELECT 
    d.master_customer_name,
    d.region,
    g.quarter_start,
    g.total_spend,
    g.is_new_customer,
    g.total_revenue,
    g.total_cogs,
    g.ending_ar
FROM workspace.gold.customer_quarterly_summary g
JOIN workspace.silver.dim_customer d 
    ON g.customer_key = d.customer_key;
