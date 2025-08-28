{{ config(
    tags=["six_hourly"]
) }}

{{ simple_cte([
    ('rpt_gtm_crm_actuals','rpt_gtm_crm_actuals'),
    ('rpt_gtm_pivoted_targets', 'rpt_gtm_pivoted_targets'),
    ('dim_date','dim_date'),
    ('dim_crm_user_hierarchy', 'dim_crm_user_hierarchy'),
    ('dim_order_type', 'dim_order_type'),
    ('dim_sales_qualified_source', 'dim_sales_qualified_source')
    ('rpt_crm_opportunity_pipeline_snapshot', 'rpt_crm_opportunity_pipeline_snapshot')
]) }},

--scaffold

scaffold AS (

  -- live actuals
  SELECT DISTINCT
    rpt_gtm_crm_actuals.actual_date_id AS date_id,
    rpt_gtm_crm_actuals.dim_crm_current_account_set_hierarchy_sk,
    rpt_gtm_crm_actuals.dim_order_type_id,
    rpt_gtm_crm_actuals.dim_sales_qualified_source_id
  FROM rpt_gtm_crm_actuals

  UNION

  -- pipeline snapshot actuals
  SELECT DISTINCT
    dim_date.date_id,
    dim_crm_current_account_set_hierarchy_sk,
    dim_order_type.order_type_id,
    dim_sales_qualified_source.sales_qualified_source_id
  FROM rpt_crm_opportunity_pipeline_snapshot
  LEFT JOIN prod.common.dim_date
  ON rpt_crm_opportunity_pipeline_snapshot.close_date = dim_date.date_actual
  LEFT JOIN prod.common.dim_order_type
  ON rpt_crm_opportunity_pipeline_snapshot.order_type = dim_order_type.order_type
  LEFT JOIN prod.common.dim_sales_qualified_source
  ON rpt_crm_opportunity_pipeline_snapshot.sales_qualified_source_name = dim_sales_qualified_source.sales_qualified_source_name
  
  UNION

  --targets
  SELECT DISTINCT
    rpt_gtm_pivoted_targets.target_date_id,
    rpt_gtm_pivoted_targets.dim_crm_user_hierarchy_sk,
    rpt_gtm_pivoted_targets.dim_order_type_id,
    rpt_gtm_pivoted_targets.dim_sales_qualified_source_id
  FROM rpt_gtm_pivoted_targets

),

base AS (
  SELECT
    scaffold.date_id,
    scaffold.dim_crm_current_account_set_hierarchy_sk,
    scaffold.dim_order_type_id,
    scaffold.dim_sales_qualified_source_id,
    dim_crm_user_hierarchy.crm_user_geo,
    dim_crm_user_hierarchy.crm_user_region,
    dim_crm_user_hierarchy.crm_user_area,
    dim_crm_user_hierarchy.crm_user_business_unit,
    dim_crm_user_hierarchy.crm_user_sales_segment,
    dim_crm_user_hierarchy.crm_user_role_level_1,
    dim_crm_user_hierarchy.crm_user_role_level_2,
    dim_crm_user_hierarchy.crm_user_role_level_3,
    dim_crm_user_hierarchy.crm_user_role_level_4,
    dim_crm_user_hierarchy.crm_user_role_level_5,
    dim_crm_user_hierarchy.crm_user_role_name,
    dim_crm_user_hierarchy.crm_user_geo_pubsec_segment,
    dim_order_type.order_type_grouped,
    dim_order_type.order_type_name,
    dim_sales_qualified_source.sales_qualified_source_name,
    dim_sales_qualified_source.sales_qualified_source_grouped,
    dim_date.fiscal_quarter_name_fy,
    dim_date.date_actual,
    dim_date.day_of_fiscal_quarter,
    dim_date.day_of_month,
    dim_date.day_of_fiscal_year,
    dim_date.day_of_year,
    dim_date.first_day_of_month,
    dim_date.first_day_of_fiscal_quarter,
    dim_date.last_day_of_fiscal_quarter,
    dim_date.last_day_of_fiscal_year,
    dim_date.last_day_of_month,
    dim_date.first_day_of_fiscal_year,
    dim_date.fiscal_month_name,
    dim_date.fiscal_year,
    dim_date.first_day_of_year,
    dim_date.week_of_fiscal_quarter, 
    dim_date.current_first_day_of_fiscal_quarter,
    dim_date.day_of_fiscal_quarter_normalised,
    dim_date.week_of_fiscal_quarter_normalised,
    dim_date.day_of_fiscal_year_normalised
  FROM scaffold
  INNER JOIN dim_crm_user_hierarchy
    ON scaffold.dim_crm_current_account_set_hierarchy_sk = dim_crm_user_hierarchy.dim_crm_user_hierarchy_sk
  INNER JOIN dim_order_type
    ON scaffold.dim_order_type_id = dim_order_type.dim_order_type_id
  INNER JOIN dim_sales_qualified_source
    ON scaffold.dim_sales_qualified_source_id = dim_sales_qualified_source.dim_sales_qualified_source_id
  FULL OUTER JOIN dim_date
    ON scaffold.date_id = dim_date.date_id
)

SELECT *
FROM base


--

select distinct
report_role_level_1 as role_level_1,
report_role_level_2 as role_level_2,
report_role_level_3 as role_level_3,
report_geo_pubsec_segment,
order_type_grouped,
sdr_sqs_or_not as sales_qualified_source_name,
pipeline_created_fiscal_quarter_name as fiscal_quarter_name,
pipeline_created_date as date,
DATEDIFF(quarter,pipeline_created_fiscal_quarter_date,d.current_first_day_of_fiscal_quarter) as relative_quarter,
pipeline_week_of_fiscal_quarter as week_of_fiscal_quarter,
d.current_week_of_fiscal_quarter_normalised as current_week_of_fiscal_quarter_normalised
from restricted_safe_common_mart_sales.rpt_crm_opportunity_pipeline_snapshot p
left join common.dim_Date d 
ON p.pipeline_created_date = d.date_actual

UNION 

select distinct
crm_user_role_level_1 as role_level_1,
crm_user_role_level_2 as role_level_2,
crm_user_role_level_3 as role_level_3,
CASE WHEN crm_user_role_level_2 = 'AMER_PUBSEC' then 'AMER-PUBSEC' else crm_user_role_level_1 end as report_geo_pubsec_segment,
order_type_grouped,
sales_qualified_source_name,
d.fiscal_quarter_name_fy as fiscal_quarter_name,
d.date_actual as date,
DATEDIFF(quarter,d.first_day_of_fiscal_quarter,d.current_first_day_of_fiscal_quarter) as relative_quarter,
d.week_of_fiscal_quarter_normalised as week_of_fiscal_quarter,
d.current_week_of_fiscal_quarter_normalised as current_week_of_fiscal_quarter_normalised
from restricted_safe_common_mart_sales.mart_sales_funnel_target_daily t 
left join common.dim_date d 
ON t.target_date = d.date_actual
where d.fiscal_year = d.current_fiscal_year