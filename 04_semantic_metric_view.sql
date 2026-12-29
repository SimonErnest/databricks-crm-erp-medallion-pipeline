-- ============================================================================
-- Step 4: Semantic & BI Layer (Unity Catalog Metric View - YAML v1.1)
-- Purpose: Govern Total Revenue, Gross Margin %, CAC, and DSO (Days) in Unity
--          Catalog so AI/BI Dashboards and Genie calculate identical ratios
--          dynamically at any dimensional slice.
-- ============================================================================

CREATE OR REPLACE VIEW workspace.gold.executive_kpi_metrics
WITH METRICS
LANGUAGE YAML
AS $$
version: 1.1
comment: "Governed CRM and ERP KPIs for BI dashboards"
source: workspace.gold.customer_quarterly_summary

joins:
  - name: customer
    source: workspace.silver.dim_customer
    'on': source.customer_key = customer.customer_key
    rely:
      at_most_one_match: true

fields:
  - name: quarter_start
    display_name: "Quarter"
    expr: source.quarter_start
  - name: region
    display_name: "Sales Region"
    expr: customer.region
  - name: customer_name
    display_name: "Customer"
    expr: customer.master_customer_name

measures:
  # Base additive measures
  - name: total_revenue
    display_name: "Total Revenue"
    expr: SUM(source.total_revenue)
    format:
      type: currency
      currency_code: USD
      decimal_places:
        type: exact
        places: 0

  - name: total_cogs
    display_name: "Cost of Goods Sold"
    expr: SUM(source.total_cogs)

  - name: total_marketing_spend
    display_name: "Marketing Spend"
    expr: SUM(source.total_spend)

  - name: new_customers
    display_name: "New Customers"
    expr: SUM(source.is_new_customer)

  - name: ending_ar
    display_name: "Open AR"
    expr: SUM(source.ending_ar)

  # Composed ratio KPIs (calculated dynamically at any slice)
  - name: gross_margin_pct
    display_name: "Gross Margin %"
    expr: (MEASURE(total_revenue) - MEASURE(total_cogs)) / NULLIF(MEASURE(total_revenue), 0)
    format:
      type: percentage
      decimal_places:
        type: exact
        places: 1

  - name: cac
    display_name: "CAC"
    expr: MEASURE(total_marketing_spend) / NULLIF(MEASURE(new_customers), 0)
    format:
      type: currency
      currency_code: USD
      decimal_places:
        type: exact
        places: 2

  - name: dso_days
    display_name: "DSO (Days)"
    expr: (MEASURE(ending_ar) / NULLIF(MEASURE(total_revenue), 0)) * 90
    format:
      type: number
      decimal_places:
        type: exact
        places: 1
$$;

-- Validation query simulating an executive BI dashboard slice by region
SELECT 
    quarter_start,
    region,
    MEASURE(total_revenue) AS revenue,
    ROUND(MEASURE(gross_margin_pct) * 100, 1) AS gross_margin_pct,
    MEASURE(cac) AS cac,
    ROUND(MEASURE(dso_days), 1) AS dso_days
FROM workspace.gold.executive_kpi_metrics
GROUP BY 1, 2
ORDER BY 1 DESC, 3 DESC;
