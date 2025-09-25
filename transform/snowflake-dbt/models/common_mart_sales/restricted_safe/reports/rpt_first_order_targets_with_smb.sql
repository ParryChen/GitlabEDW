{{ simple_cte([
    ('targets','fct_sales_funnel_target_pivoted'),
    ('smb_targets','sheetload_smb_fy26_new_logo_target_source'),
    ('user','dim_crm_user_hierarchy'),
    ('sqs','dim_sales_qualified_source')
]) }},

smb_targets_aggregated AS (

  SELECT 
    fiscal_quarter,
    role_level_1,
    sales_qualified_source_name,
    quarterly_target_smb
  FROM smb_targets

),

targets_aggregated AS (

  SELECT 
    targets.fiscal_quarter_name_fy,
    user.role_level_1,
    sales_qualified_source_name,
    SUM(new_logos_quarterly_allocated_target)
  FROM targets
  LEFT JOIN user
  ON targets.dim_crm_user_hierarchy_sk = user.dim_crm_user_hierarchy_sk
  LEFT JOIN sqs
  ON targets.dim_sales_qualified_source_id = sqs.dim_sales_qualified_source_id

),

unioned AS (

SELECT *
FROM smb_targets_aggregated

UNION ALL

SELECT *
FROM targets_aggregated

)

SELECT *
FROM unioned