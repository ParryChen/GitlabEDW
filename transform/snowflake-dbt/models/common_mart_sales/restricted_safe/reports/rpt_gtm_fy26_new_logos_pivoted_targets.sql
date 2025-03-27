{{ simple_cte([
    ('dim_date','dim_date'),
    ('targets', 'fct_sales_funnel_target_daily')
]) }},

targets_dates AS (
  SELECT DISTINCT
    targets.target_date,
    targets.target_date_id,
    targets.report_target_date,
    dim_date.fiscal_quarter_name_fy,
    targets.dim_crm_user_hierarchy_sk,
    targets.dim_sales_qualified_source_id,
    targets.dim_order_type_id,
    targets.user_segment,
    targets.kpi_name,
    targets.daily_allocated_target,
    targets.mtd_allocated_target,
    targets.qtd_allocated_target,
    targets.ytd_allocated_target
  FROM targets
  LEFT JOIN dim_date
    ON targets.target_date_id = dim_date.date_id
  WHERE dim_date.fiscal_year = 2026
    AND kpi_name = 'New Logos'

),

pivoted_targets AS (
  SELECT
    target_date,
    target_date_id,
    report_target_date,
    fiscal_quarter_name_fy,
    dim_crm_user_hierarchy_sk,
    dim_sales_qualified_source_id,
    dim_order_type_id,
    user_segment,
    "'New Logos'"                AS new_logos_daily_allocated_target
  FROM (
    SELECT *
    FROM targets_dates
    PIVOT (
      SUM(daily_allocated_target)
      FOR kpi_name IN ('New Logos')
    ) AS pvt
  )

),

mtd_pivoted_targets AS (
  SELECT
    target_date,
    target_date_id,
    report_target_date,
    fiscal_quarter_name_fy,
    dim_crm_user_hierarchy_sk,
    dim_sales_qualified_source_id,
    dim_order_type_id,
    user_segment,
    "'New Logos'"                AS mtd_new_logos_target
  FROM (
    SELECT *
    FROM targets_dates
    PIVOT (
      SUM(mtd_allocated_target)
      FOR kpi_name IN ('New Logos')
    ) AS pvt
  )

),

qtd_pivoted_targets AS (
  SELECT
    target_date,
    target_date_id,
    report_target_date,
    fiscal_quarter_name_fy,
    dim_crm_user_hierarchy_sk,
    dim_sales_qualified_source_id,
    dim_order_type_id,
    user_segment,
    "'New Logos'"                AS qtd_new_logos_target
  FROM (
    SELECT *
    FROM targets_dates
    PIVOT (
      SUM(qtd_allocated_target)
      FOR kpi_name IN ('New Logos')
    ) AS pvt
  )

),

ytd_pivoted_targets AS (
  SELECT
    target_date,
    target_date_id,
    report_target_date,
    fiscal_quarter_name_fy,
    dim_crm_user_hierarchy_sk,
    dim_sales_qualified_source_id,
    dim_order_type_id,
    user_segment,
    "'New Logos'"                AS ytd_new_logos_target
  FROM (
    SELECT *
    FROM targets_dates
    PIVOT (
      SUM(ytd_allocated_target)
      FOR kpi_name IN ('New Logos')
    ) AS pvt
  )

),

final AS ( -- need to use the MAX function in order to deal with the nulls from the various CTE's otherwise we get four of the same key per row
  SELECT DISTINCT
    --dimensions
    pivoted_targets.target_date,
    pivoted_targets.target_date_id,
    pivoted_targets.fiscal_quarter_name_fy,
    pivoted_targets.dim_crm_user_hierarchy_sk,
    pivoted_targets.dim_sales_qualified_source_id,
    pivoted_targets.dim_order_type_id,
    pivoted_targets.user_segment,
    -- daily allocated targets
    MAX(pivoted_targets.new_logos_daily_allocated_target)        AS new_logos_daily_allocated_target,
    --mtd targets
    MAX(mtd_pivoted_targets.mtd_new_logos_target)                AS mtd_new_logos_daily_allocated_target,
    --qtd targets
    MAX(qtd_pivoted_targets.qtd_new_logos_target)                AS qtd_new_logos_daily_allocated_target,
    -- ytd targets
    MAX(ytd_pivoted_targets.ytd_new_logos_target)                AS ytd_new_logos_daily_allocated_target
  FROM pivoted_targets
  LEFT JOIN mtd_pivoted_targets
    ON pivoted_targets.target_date = mtd_pivoted_targets.target_date
      AND pivoted_targets.dim_sales_qualified_source_id = mtd_pivoted_targets.dim_sales_qualified_source_id
      AND pivoted_targets.dim_order_type_id = mtd_pivoted_targets.dim_order_type_id
      AND pivoted_targets.dim_crm_user_hierarchy_sk = mtd_pivoted_targets.dim_crm_user_hierarchy_sk
  LEFT JOIN qtd_pivoted_targets
    ON pivoted_targets.target_date = qtd_pivoted_targets.target_date
      AND pivoted_targets.dim_sales_qualified_source_id = qtd_pivoted_targets.dim_sales_qualified_source_id
      AND pivoted_targets.dim_order_type_id = qtd_pivoted_targets.dim_order_type_id
      AND pivoted_targets.dim_crm_user_hierarchy_sk = qtd_pivoted_targets.dim_crm_user_hierarchy_sk
  LEFT JOIN ytd_pivoted_targets
    ON pivoted_targets.target_date = ytd_pivoted_targets.target_date
      AND pivoted_targets.dim_sales_qualified_source_id = ytd_pivoted_targets.dim_sales_qualified_source_id
      AND pivoted_targets.dim_order_type_id = ytd_pivoted_targets.dim_order_type_id
      AND pivoted_targets.dim_crm_user_hierarchy_sk = ytd_pivoted_targets.dim_crm_user_hierarchy_sk
  GROUP BY ALL
)

SELECT *
FROM final