# End-to-End CRM & ERP Analytics Pipeline in Databricks

An end-to-end data engineering and analytics project built in **Databricks SQL** using the **Medallion Architecture** (`Bronze → Silver → Gold → BI/Genie`). This pipeline unifies fragmented front-office **CRM** data (leads, deals, marketing spend) with back-office **ERP** data (invoices, COGS, open accounts receivable) into a single governed semantic layer.

---

## Architecture Overview

GitHub renders the Mermaid diagram below automatically to illustrate how raw source tables flow through deduplication, entity resolution, grain-aligned aggregation, and governed BI consumption:

```mermaid
flowchart LR
    subgraph Bronze ["1. Bronze Layer (Raw Ingestion)"]
        B1[("crm_accounts\n(Duplicates & Informal Names)")]
        B2[("crm_opportunities\n(Deals & Marketing Spend)")]
        B3[("erp_customers\n(Legal Entity Names)")]
        B4[("erp_invoices\n(Revenue, COGS, Open AR)")]
        ``` 
    end

    subgraph Silver ["2. Silver Layer (Star Schema)"]
        S1[("dim_customer\n(ROW_NUMBER Dedup +\nTiered Entity Resolution)")]
        S2[("fact_crm_opportunities")]
        S3[("fact_erp_sales")]
    end

    subgraph Gold ["3. Gold Layer (Grain-Aligned)"]
        G1[("customer_quarterly_summary\n(CTE Pre-Aggregation &\nFULL OUTER JOIN)")]
    end

    subgraph Semantic ["4. Semantic & BI Layer"]
        M1[["executive_kpi_metrics\n(Unity Catalog Metric View - YAML v1.1)"]]
        BI1["AI/BI Dashboard\n(Counters, Charts & Filters)"]
        BI2["Databricks Genie Space\n(Natural-Language Q&A)"]
    end

    B1 --> S1
    B3 --> S1
    B2 --> S2
    B4 --> S3

    S1 --> G1
    S2 --> G1
    S3 --> G1

    G1 --> M1
    M1 --> BI1
    M1 --> BI2

databricks-crm-erp-medallion-pipeline/
├── README.md                              # Project documentation, architecture, & visual results
├── sql/
│   ├── 01_bronze_ingestion.sql            # Raw CRM & ERP tables with duplicates and naming variations
│   ├── 02_silver_entity_resolution.sql    # ROW_NUMBER() deduplication & tiered customer matching
│   ├── 03_gold_executive_summary.sql      # Grain-aligned CTE joins into customer_quarterly_summary
│   └── 04_semantic_metric_view.sql        # Unity Catalog Metric View (YAML v1.1) & BI query
└── assets/
    ├── aibi_dashboard.png                 # Screenshot of published Databricks AI/BI Dashboard
    └── genie_space_demo.png               # Screenshot of Genie natural-language Q&A + generated SQL

