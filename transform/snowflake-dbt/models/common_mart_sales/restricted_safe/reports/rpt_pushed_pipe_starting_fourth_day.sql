{{ simple_cte([
    ('dim_date', 'dim_date'),
    ('mart_crm_opportunity_daily_snapshot', 'mart_crm_opportunity_daily_snapshot'),
]) }},

final AS (

  SELECT
    mart_crm_opportunity_daily_snapshot.snapshot_fiscal_quarter_date AS starting_snapshot_fiscal_quarter_date,
    mart_crm_opportunity_daily_snapshot.snapshot_fiscal_quarter_name AS starting_snapshot_fiscal_quarter_name_fy,
    mart_crm_opportunity_daily_snapshot.dim_crm_current_account_set_hierarchy_sk,
    mart_crm_opportunity_daily_snapshot.order_type,
    mart_crm_opportunity_daily_snapshot.order_type_grouped,
    mart_crm_opportunity_daily_snapshot.sales_qualified_source_name,
    mart_crm_opportunity_daily_snapshot.stage_name,
    mart_crm_opportunity_daily_snapshot.is_stage_3_plus,
    mart_crm_opportunity_daily_snapshot.is_stage_4_plus,
    mart_crm_opportunity_daily_snapshot.report_role_level_1,
    COALESCE(report_role_level_2, report_role_level_1)               AS report_role_level_2,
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
    END                                                              AS report_role_level_3,
    SUM(open_1plus_net_arr)                                          AS starting_arr,
    COUNT(dim_crm_opportunity_id)                                    AS count_starting_opps,
    COUNT(DISTINCT dim_crm_opportunity_id)                           AS countd_starting_opps
  FROM {{ ref('mart_crm_opportunity_daily_snapshot') }}
  LEFT JOIN prod.common.dim_date
    ON mart_crm_opportunity_daily_snapshot.snapshot_date = dim_date.date_actual
  WHERE (
    dim_date.fiscal_year = dim_date.current_fiscal_year
    OR dim_date.fiscal_year = dim_date.current_fiscal_year - 1
  )
  AND mart_crm_opportunity_daily_snapshot.is_eligible_open_pipeline = TRUE                           -- is eligible open pipe
  AND mart_crm_opportunity_daily_snapshot.snapshot_fiscal_quarter_date = close_fiscal_quarter_date    --is closing this snapshot quarter on day 4
  AND mart_crm_opportunity_daily_snapshot.close_fiscal_quarter_date IS NOT NULL                       -- has a close date
  AND dim_date.day_of_fiscal_quarter_normalised = 4              -- is four days after first day of quarter
  GROUP BY 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12
)

SELECT *
FROM final
