{{ config(
    materialized='table',
    tags=["six_hourly"]
) }}

{{ simple_cte([
    ('dim_date', 'dim_date'),
    ('fct_crm_attribution_touchpoint', 'fct_crm_attribution_touchpoint')
]) }}

, third_business_days AS (
  --Get all third business days with quarter information for both snapshot dates and current quarter logic
  SELECT
    date_day,
    fiscal_year,
    fiscal_quarter,
    fiscal_quarter_name_fy,
    first_day_of_fiscal_quarter,
    --LAG values for snapshot dates (looking at previous quarter from each 3rd business day)
    LAG(fiscal_year, 1) OVER (ORDER BY date_day)            AS snapshot_fiscal_year,
    LAG(fiscal_quarter, 1) OVER (ORDER BY date_day)         AS snapshot_fiscal_quarter,
    LAG(fiscal_quarter_name_fy, 1) OVER (ORDER BY date_day) AS snapshot_fiscal_quarter_name_fy,
    --Check if current date has passed this third business day
    CASE 
      WHEN CURRENT_DATE - 1 >= date_day 
        THEN TRUE 
      ELSE FALSE 
    END AS is_past_third_business_day,
    --Get the previous quarter name for live data logic
    LAG(fiscal_quarter_name_fy, 1) OVER (ORDER BY first_day_of_fiscal_quarter) AS previous_fiscal_quarter_name_fy
  FROM dim_date
  WHERE is_third_business_day_of_fiscal_quarter = 1
    AND date_day <= CURRENT_DATE + 90 

),

current_date_values AS (
  --Get current date values to be used across all rows
  SELECT
    dim_date.current_date_actual                              AS current_date_actual,
    dim_date.current_day_of_fiscal_quarter_normalised         AS current_day_of_fiscal_quarter,
    dim_date.current_day_of_fiscal_year                       AS current_day_of_fiscal_year,
    dim_date.fiscal_quarter_name_fy                           AS current_fiscal_quarter_name_fy,
    dim_date.fiscal_year                                      AS current_fiscal_year,
    third_business_days.is_past_third_business_day,
    third_business_days.previous_fiscal_quarter_name_fy
  FROM dim_date
  LEFT JOIN third_business_days
    ON dim_date.fiscal_quarter_name_fy = third_business_days.fiscal_quarter_name_fy
  WHERE dim_date.date_day = CURRENT_DATE - 1

),

quarters_to_use_live AS (
  --Determine which quarters should use live data
  SELECT 
    current_fiscal_quarter_name_fy AS fiscal_quarter_name_fy
  FROM current_date_values
  
  UNION
  
  SELECT 
    previous_fiscal_quarter_name_fy AS fiscal_quarter_name_fy
  FROM current_date_values
  WHERE is_past_third_business_day = FALSE
    AND previous_fiscal_quarter_name_fy IS NOT NULL

),

snapshot_dates AS (
  --Filter third business days for snapshot logic
  SELECT
    date_day,
    snapshot_fiscal_year AS fiscal_year,
    snapshot_fiscal_quarter AS fiscal_quarter,
    snapshot_fiscal_quarter_name_fy AS fiscal_quarter_name_fy
  FROM third_business_days
  WHERE date_day <= CURRENT_DATE - 1
    AND snapshot_fiscal_quarter_name_fy IS NOT NULL

),

mgp_opportunities AS (
  --Get MGP flag from attribution touchpoint (distinct needed to handle touchpoint grain)
  SELECT DISTINCT
    dim_crm_opportunity_id,
    is_mgp_opportunity
  FROM fct_crm_attribution_touchpoint
  WHERE is_mgp_opportunity = TRUE

)

SELECT *
FROM mgp_opportunities

