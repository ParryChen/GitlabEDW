{{ simple_cte([
    ('dim_date', 'dim_date'),
    ('mart_crm_opportunity_daily_snapshot', 'mart_crm_opportunity_daily_snapshot'),
]) }},

final AS (
  SELECT
    MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT.snapshot_fiscal_quarter_date                       AS starting_snapshot_fiscal_quarter_date,
    MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT.snapshot_fiscal_quarter_name                      AS starting_snapshot_fiscal_quarter_name_fy,
    MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT.dim_crm_current_account_set_hierarchy_sk,
    MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT.order_type,
    MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT.order_type_grouped,
    MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT.sales_qualified_source_name,
    MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT.stage_name,
    MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT.is_stage_3_plus,
    MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT.is_stage_4_plus,
    MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT.report_role_level_1,
    COALESCE(report_role_level_2, report_role_level_1) AS report_role_level_2,
    CASE
      WHEN report_role_level_3 IS NULL AND report_role_level_2 IS NULL
        THEN report_role_level_1
      WHEN report_role_level_3 IS NULL AND report_role_level_2 IS NOT NULL
        THEN report_role_level_2
      WHEN report_role_level_3 IS NOT NULL AND report_role_level_3 LIKE ('EMEA_COMM_NEUR%')
        THEN report_role_level_4
      WHEN report_role_level_3 LIKE ('EMEA_META%') THEN 'EMEA_META'
      WHEN report_role_level_3 LIKE ('EMEA_TELCO%') THEN 'EMEA_TELCO'
      WHEN report_role_level_3 LIKE ('APJ_JAPAN%') THEN 'APJ_JAPAN'
      ELSE report_role_level_3
    END                                                AS report_role_level_3,
    SUM(open_1plus_net_arr)                            AS starting_arr,
    COUNT(dim_crm_opportunity_id)                      AS count_starting_opps,
    COUNT(DISTINCT dim_crm_opportunity_id)             AS countd_starting_opps
  FROM prod.RESTRICTED_SAFE_COMMON_MART_SALES.mart_crm_opportunity_daily_snapshot
  LEFT JOIN prod.common.dim_date 
    ON dim_date.date_actual = MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT.snapshot_date
  WHERE (DIM_DATE.fiscal_year = dim_date.CURRENT_FISCAL_YEAR
             OR DIM_DATE.fiscal_year = dim_date.CURRENT_FISCAL_YEAR-1)
    AND MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT.is_eligible_open_pipeline = TRUE                           -- is eligible open pipe
    AND MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT.snapshot_fiscal_quarter_date = close_fiscal_quarter_date    --is closing this snapshot quarter on day 4
    AND MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT.close_fiscal_quarter_date IS NOT NULL                       -- has a close date
    AND MART_CRM_OPPORTUNITY_DAILY_SNAPSHOT.day_of_fiscal_quarter_normalised = 4              -- is four days after first day of quarter
  GROUP BY 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12
)

SELECT *
FROM final