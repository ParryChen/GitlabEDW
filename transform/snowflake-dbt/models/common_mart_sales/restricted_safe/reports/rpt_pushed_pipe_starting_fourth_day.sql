{{ simple_cte([
    ('dim_date', 'dim_date'),
    ('mart_crm_opportunity_daily_snapshot', 'mart_crm_opportunity_daily_snapshot'),
]) }},

final AS (
  SELECT
    snapshot_fiscal_quarter_date                        AS starting_snapshot_fiscal_quarter_date,
    fiscal_quarter_name_fy                              AS starting_snapshot_fiscal_quarter_name_fy,
    dim_crm_current_account_set_hierarchy_sk,
    order_type,
    order_type_grouped,
    sales_qualified_source_name,
    stage_name,
    is_stage_3_plus,
    is_stage_4_plus,
    report_role_level_1,
    COALESCE (report_role_level_2, report_role_level_1) AS report_role_level_2,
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
    END                                                 AS report_role_level_3,
    SUM(open_1plus_net_arr)                             AS starting_arr,
    COUNT(dim_crm_opportunity_id)                       AS count_starting_opps,
    COUNT(DISTINCT dim_crm_opportunity_id)              AS countd_starting_opps
  FROM mart_crm_opportunity_daily_snapshot
  LEFT JOIN dim_date
    ON mart_crm_opportunity_daily_snapshot.snapshot_date = dim_date.date_actual
  WHERE fiscal_year IN ('2024', '2025')
    AND is_open = TRUE  -- is open
    AND is_eligible_open_pipeline = TRUE                           -- is eligible open pipe
    AND snapshot_fiscal_quarter_date = close_fiscal_quarter_date    --is closing this snapshot quarter on day 4
    AND close_fiscal_quarter_date IS NOT NULL                       -- has a close date
    AND day_of_fiscal_quarter_normalised = 4              -- is four days after first day of quarter
    AND close_fiscal_quarter_date IS NOT NULL                       -- has a close date
  GROUP BY 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12
)

SELECT *
FROM final
