{{ config({
  "materialized": "table",
  "tags": ["product", "mnpi_exception"]
  })
}}

WITH mart_arr AS ( 
    
    SELECT 
        arr_month,                              -- Month for ARR reporting period
        crm_account_name,                       -- Customer account name from CRM
        dim_crm_account_id,                     -- Unique customer account identifier
        SPLIT_PART(product_tier_name,' - ',2)   AS product_tier_clean,  -- Extract tier name (removes prefix before " - ")
        product_delivery_type,                  -- How product is delivered (cloud, on-prem, etc.)
        parent_crm_account_region,              -- Geographic region of parent account
        parent_crm_account_sales_segment,       -- Sales segment classification
        parent_crm_account_industry,            -- Industry vertical classification
        SUM(mrr)                                AS mrr,         -- Monthly Recurring Revenue (aggregated)
        SUM(arr)                                AS arr,         -- Annual Recurring Revenue (aggregated)
        SUM(quantity)                           AS seat_count   -- Total licensed seats/users (aggregated)
    FROM {{ ref('mart_arr') }}
    WHERE arr_month = DATE_TRUNC('month', DATEADD(month, -1, current_date)) -- Filter to latest complete month
        AND product_category = 'Base Products'                              -- Only include base product offerings
        AND is_licensed_user_base_product = TRUE                           -- Only licensed user products
    GROUP BY ALL                                -- Group by all non-aggregated columns
    ORDER BY 1 ASC                            -- Order by month ascending

), metric_name_customers AS (

    SELECT
        ping_created_date_month,                -- Month when usage ping was created
        product_entity_id,                      -- Unique product entity identifier
        crm_account_name,                       -- Customer account name (for joining)
        dim_crm_account_id,                     -- Customer account ID (for joining)
        ping_product_tier,                      -- Product tier from usage ping data
        ping_deployment_type,                   -- Deployment type from ping (cloud/self-managed)
        section_name,                           -- Product section/module name
        metrics_path,                           -- Hierarchical path to the specific metric
        MAX(monthly_metric_value)               AS monthly_metric_value,  -- Highest monthly usage value
        MAX(metric_value)                       AS total_metric_value     -- Highest total usage value
    FROM {{ ref('wk_mart_ping_product_entity_metric_monthly_all_deployments') }}
    WHERE monthly_metric_value > 0                                        -- Only include active usage
        AND ping_created_date_month = DATE_TRUNC('month', DATEADD(month, -1, current_date)) -- Latest full month
    GROUP BY ALL                               -- Group by all non-aggregated columns

), base AS (
    -- ---------------------------------------------------------------------------------
    -- CTE 3: Combined Dataset with Seat Count Segmentation
    -- ---------------------------------------------------------------------------------
    -- Joins ARR data with usage metrics and creates seat count bins for analysis
    -- Includes comprehensive customer and product attributes for reporting
    -- ---------------------------------------------------------------------------------

    SELECT 
        m.arr_month                             AS reporting_month,          -- Standardized reporting month
        m.crm_account_name,                                                 -- Customer name
        m.dim_crm_account_id,                                               -- Customer ID
        m.product_tier_clean                    AS product_tier,            -- Cleaned product tier name
        m.parent_crm_account_region,                                        -- Customer region
        m.parent_crm_account_sales_segment,                                 -- Sales segment
        m.parent_crm_account_industry,                                      -- Industry classification
        m.mrr,                                                              -- Monthly recurring revenue
        m.arr,                                                              -- Annual recurring revenue
        m.seat_count,                                                       -- Number of licensed seats
        a.ping_deployment_type,                                             -- Deployment method from usage data
        a.metrics_path,                                                     -- Metric hierarchy path
        
        -- ---------------------------------------------------------------------------------
        -- Seat Count Segmentation Logic
        -- ---------------------------------------------------------------------------------
        -- Creates meaningful size buckets based on seat count for customer segmentation
        -- Bin ranges informed by percentile calculations performed on 2024-04-15
        -- ---------------------------------------------------------------------------------
        CASE WHEN seat_count BETWEEN 1 AND 5 THEN '1 - 5'
             WHEN seat_count BETWEEN 6 AND 10 THEN '6 - 10'
             WHEN seat_count BETWEEN 11 AND 15 THEN '11 - 15'
             WHEN seat_count BETWEEN 16 AND 25 THEN '16 - 25'
             WHEN seat_count BETWEEN 26 AND 35 THEN '26 - 35'
             WHEN seat_count BETWEEN 36 AND 55 THEN '36 - 55'
             WHEN seat_count BETWEEN 56 AND 85 THEN '56 - 85'
             WHEN seat_count BETWEEN 86 AND 150 THEN '86 - 150'
             WHEN seat_count BETWEEN 151 AND 350 THEN '151 - 350'
             WHEN seat_count > 350 THEN '> 350'
             ELSE 'error'                       -- Catch-all for unexpected values
        END                                     AS seat_count_bins,
        
        a.section_name,                                                     -- Product section from usage data
        a.monthly_metric_value,                                             -- Monthly usage metric
        a.total_metric_value                                                -- Total usage metric
    FROM mart_arr m
    INNER JOIN metric_name_customers a
        ON a.dim_crm_account_id = m.dim_crm_account_id                      -- Join on customer ID
        AND a.ping_created_date_month = m.arr_month                         -- Join on same reporting month
        AND LOWER(a.ping_product_tier) = LOWER(m.product_tier_clean)        -- Join on product tier (case-insensitive)
    ORDER BY 2                                 -- Order by customer name

)

SELECT 
    * 
FROM base
