{{ config(materialized='table') }}
{% set min_date = "'2023-02-01'" %}  -- earliest date required for reporting in this table

{{ simple_cte([
    ('mart_crm_person', 'mart_crm_person'),
    ('mart_crm_touchpoint', 'mart_crm_touchpoint'),
    ('mart_crm_attribution_touchpoint', 'mart_crm_attribution_touchpoint'),
    ('mart_crm_account', 'mart_crm_account'),
    ('dim_campaign', 'dim_campaign'),
    ('fct_campaign', 'fct_campaign'),
    ('mart_crm_opportunity', 'mart_crm_opportunity'),
    ('mart_crm_opportunity_daily_snapshot', 'mart_crm_opportunity_daily_snapshot'),
    ('dim_date', 'dim_date'),
    ('dim_crm_user', 'dim_crm_user')
]) }}

, snapshot_dates AS (
  --Snapshot on the 3rd business day of the current quarter for final previous quarter's numbers.
  SELECT
    date_day,
    LAG(fiscal_year, 1) OVER (ORDER BY date_day)            AS fiscal_year,
    LAG(fiscal_quarter, 1) OVER (ORDER BY date_day)         AS fiscal_quarter,
    LAG(fiscal_quarter_name_fy, 1) OVER (ORDER BY date_day) AS fiscal_quarter_name_fy
  FROM dim_date
  WHERE (
    is_third_business_day_of_fiscal_quarter = 1
    AND date_day <= current_date_actual
  )
    AND date_day BETWEEN '2023-01-31' AND CURRENT_DATE - 1
  QUALIFY LAG(fiscal_quarter_name_fy, 1) OVER (ORDER BY date_day) IS NOT NULL
)

, mart_crm_opportunity_daily_snapshot_filtered AS (
  SELECT 
  dim_crm_opportunity_id,
  dim_crm_account_id,
  order_type,
  net_arr,
  pipeline_created_fiscal_quarter_name,
  pipeline_created_date,
  snapshot_date
  FROM 
    mart_crm_opportunity_daily_snapshot
  WHERE 
    pipeline_created_date >= {{ min_date }}
)

, mart_crm_opportunity_filtered AS (
  SELECT
    dim_crm_opportunity_id,
    dim_crm_account_id,
    order_type,
    pipeline_created_date,
    sales_accepted_date,
    sales_qualified_source_name,
    sdr_or_bdr,
    stage_name,
    close_date,
    close_fiscal_quarter_name,
    created_date,
    subscription_type,
    forecast_category_name,
    days_in_stage,
    fpa_master_bookings_flag,
    is_booked_net_arr,
    is_closed,
    is_credit,
    is_edu_oss,
    is_eligible_age_analysis,
    is_net_arr_pipeline_created,
    is_eligible_open_pipeline,
    is_lost,
    is_open,
    new_logo_count,
    is_refund,
    is_registration_from_portal,
    is_renewal,
    is_sao,
    is_web_portal_purchase,
    is_won,
    opportunity_category,
    opportunity_name,
    parent_crm_account_geo_pubsec_segment,
    pipe_council_grouping,
    pipeline_created_fiscal_quarter_name,
    pipeline_created_fiscal_year,
    report_area,
    report_geo,
    report_region,
    report_role_level_1,
    report_role_level_2,
    report_role_level_3,
    report_role_level_4,
    report_role_level_5,
    report_segment,
    net_arr
  FROM
    mart_crm_opportunity
  WHERE
    pipeline_created_date >= {{ min_date }}
)
, opportunity_snapshot_base AS (
  SELECT
    mart_crm_opportunity_daily_snapshot_filtered.dim_crm_opportunity_id,
    mart_crm_opportunity_daily_snapshot_filtered.order_type,
    mart_crm_opportunity_daily_snapshot_filtered.net_arr,
    mart_crm_opportunity_daily_snapshot_filtered.pipeline_created_fiscal_quarter_name,
    mart_crm_opportunity_daily_snapshot_filtered.pipeline_created_date,
    mart_crm_opportunity_daily_snapshot_filtered.snapshot_date,
    dim_date.date_day                         AS pipeline_created_date_day,
    dim_date.day_of_fiscal_quarter_normalised AS pipeline_created_day_of_fiscal_quarter_normalised,
    dim_date.day_of_fiscal_year_normalised    AS pipeline_created_day_of_fiscal_year_normalised,
    dim_date.fiscal_year                      AS pipeline_created_fiscal_year
  FROM mart_crm_opportunity_daily_snapshot_filtered
  INNER JOIN snapshot_dates
    ON mart_crm_opportunity_daily_snapshot_filtered.snapshot_date = snapshot_dates.date_day
  LEFT JOIN dim_date
    ON mart_crm_opportunity_daily_snapshot_filtered.pipeline_created_date = dim_date.date_day
  WHERE mart_crm_opportunity_daily_snapshot_filtered.pipeline_created_fiscal_quarter_name = snapshot_dates.fiscal_quarter_name_fy
  QUALIFY ROW_NUMBER() OVER (PARTITION BY dim_crm_opportunity_id ORDER BY snapshot_date ASC) = 1
)
SELECT
*
from
opportunity_snapshot_base



-- , opportunity_base AS (
--   SELECT
--     mart_crm_opportunity_filtered.dim_crm_opportunity_id, 
--     mart_crm_opportunity_filtered.dim_crm_account_id,
--     mart_crm_opportunity_filtered.order_type,
--     mart_crm_opportunity_filtered.pipeline_created_date,
--     mart_crm_opportunity_filtered.sales_accepted_date,
--     mart_crm_opportunity_filtered.sales_qualified_source_name,
--     mart_crm_opportunity_filtered.sdr_or_bdr,
--     mart_crm_opportunity_filtered.stage_name,
--     mart_crm_opportunity_filtered.close_date,
--     mart_crm_opportunity_filtered.close_fiscal_quarter_name,
--     mart_crm_opportunity_filtered.created_date,
--     mart_crm_opportunity_filtered.subscription_type,
--     mart_crm_opportunity_filtered.forecast_category_name,
--     mart_crm_opportunity_filtered.days_in_stage,
--     mart_crm_opportunity_filtered.fpa_master_bookings_flag,
--     mart_crm_opportunity_filtered.is_booked_net_arr,
--     mart_crm_opportunity_filtered.is_closed,
--     mart_crm_opportunity_filtered.is_credit,
--     mart_crm_opportunity_filtered.is_edu_oss,
--     mart_crm_opportunity_filtered.is_eligible_age_analysis,
--     mart_crm_opportunity_filtered.is_net_arr_pipeline_created,
--     mart_crm_opportunity_filtered.is_eligible_open_pipeline,
--     mart_crm_opportunity_filtered.is_lost,
--     mart_crm_opportunity_filtered.is_open,
--     mart_crm_opportunity_filtered.new_logo_count,
--     mart_crm_opportunity_filtered.is_refund,
--     mart_crm_opportunity_filtered.is_registration_from_portal,
--     mart_crm_opportunity_filtered.is_renewal,
--     mart_crm_opportunity_filtered.is_sao,
--     mart_crm_opportunity_filtered.is_web_portal_purchase,
--     mart_crm_opportunity_filtered.is_won,
--     mart_crm_opportunity_filtered.opportunity_category,
--     mart_crm_opportunity_filtered.opportunity_name,
--     mart_crm_opportunity_filtered.parent_crm_account_geo_pubsec_segment,
--     mart_crm_opportunity_filtered.pipe_council_grouping,
--     mart_crm_opportunity_filtered.pipeline_created_fiscal_quarter_name,
--     mart_crm_opportunity_filtered.pipeline_created_fiscal_year,
--     pipeline_created_date.day_of_fiscal_quarter_normalised,
--     pipeline_created_date.day_of_fiscal_year_normalised,
--     pipeline_created_date.current_day_of_fiscal_quarter_normalised - 1 AS current_day_of_fiscal_quarter_normalised,
--     mart_crm_opportunity_filtered.report_area,
--     mart_crm_opportunity_filtered.report_geo,
--     mart_crm_opportunity_filtered.report_region,
--     mart_crm_opportunity_filtered.report_role_level_1,
--     mart_crm_opportunity_filtered.report_role_level_2,
--     mart_crm_opportunity_filtered.report_role_level_3,
--     mart_crm_opportunity_filtered.report_role_level_4,
--     mart_crm_opportunity_filtered.report_role_level_5,
--     mart_crm_opportunity_filtered.report_segment,
--     CASE 
--       WHEN is_net_arr_pipeline_created = 1 
--       THEN IFNULL(opportunity_snapshot_base.net_arr, mart_crm_opportunity_filtered.net_arr) 
--       ELSE 0 
--     END AS pipeline_net_arr,
--     CASE 
--       WHEN is_net_arr_pipeline_created = 1 
--         AND pipeline_created_date.day_of_fiscal_quarter_normalised < pipeline_created_date.current_day_of_fiscal_quarter 
--       THEN IFNULL(opportunity_snapshot_base_qtd.net_arr, mart_crm_opportunity_filtered.net_arr)
--       ELSE 0 
--     END AS pipeline_net_arr_qtd, 
--     mart_crm_opportunity_filtered.net_arr
--   FROM mart_crm_opportunity_filtered
--   LEFT JOIN opportunity_snapshot_base
--     ON mart_crm_opportunity_filtered.dim_crm_opportunity_id = opportunity_snapshot_base.dim_crm_opportunity_id
--   LEFT JOIN opportunity_snapshot_base_qtd
--     ON mart_crm_opportunity_filtered.dim_crm_opportunity_id = opportunity_snapshot_base_qtd.dim_crm_opportunity_id
--   LEFT JOIN dim_date AS pipeline_created_date 
--     ON mart_crm_opportunity_filtered.pipeline_created_date = pipeline_created_date.date_day
--   WHERE mart_crm_opportunity_filtered.pipeline_created_date >= {{ min_date }}
--     AND is_net_arr_pipeline_created = 1
-- )