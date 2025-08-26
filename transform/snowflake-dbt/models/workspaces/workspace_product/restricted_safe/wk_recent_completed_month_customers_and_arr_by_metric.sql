{{ config({
  "materialized": "table",
  "tags": ["product", "mnpi_exception"]
  })
}}

WITH mart_arr AS ( -- All SM customers -- multiple product tiers and delivery types can exist per customer per month
    
    SELECT 
        arr_month,
        crm_account_name,
        dim_crm_account_id,
        SPLIT_PART(product_tier_name,' - ',2)   AS product_tier_clean,
        product_delivery_type,
        parent_crm_account_region,
        parent_crm_account_sales_segment,
        parent_crm_account_industry,
        SUM(mrr)                                AS mrr,
        SUM(arr)                                AS arr,
        SUM(quantity)                           AS seat_count
    FROM {{ ref('mart_arr') }}
    WHERE arr_month = DATE_TRUNC('month', DATEADD(month, -1, current_date)) --latest full month
    AND product_category = 'Base Products'
        AND is_licensed_user_base_product = TRUE
    GROUP BY ALL
    ORDER BY 1 ASC

), metric_name_customers AS (

    SELECT
        ping_created_date_month,
        product_entity_id,
        crm_account_name, 
        dim_crm_account_id,
        ping_product_tier,
        ping_deployment_type,
        section_name,
        metrics_path,
        MAX(monthly_metric_value)               AS monthly_metric_value,
        MAX(metric_value)                       AS total_metric_value
    FROM {{ ref('wk_mart_ping_product_entity_metric_monthly_all_deployments') }}
    WHERE monthly_metric_value > 0
        AND ping_created_date_month = DATE_TRUNC('month', DATEADD(month, -1, current_date)) --latest full month;
    GROUP BY ALL

), base AS (

    SELECT 
      m.arr_month                           AS reporting_month,
      m.crm_account_name,
      m.dim_crm_account_id,
      m.product_tier_clean                  AS product_tier,
      m.parent_crm_account_region,
      m.parent_crm_account_sales_segment,
      m.parent_crm_account_industry,
      m.mrr,
      m.arr,
      m.seat_count,
      a.ping_deployment_type,
      a.metrics_path,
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
           ELSE 'error'        END          AS seat_count_bins,  -- informed by percentile calculations ran on 2024-04-15
      a.section_name,
      a.monthly_metric_value,
      a.total_metric_value
    FROM mart_arr m
    INNER JOIN metric_name_customers a
      ON a.dim_crm_account_id = m.dim_crm_account_id
      AND a.ping_created_date_month = m.arr_month
      AND LOWER(a.ping_product_tier) = LOWER(m.product_tier_clean)
    GROUP BY ALL
    ORDER BY 2

)

SELECT 
* 
FROM base
