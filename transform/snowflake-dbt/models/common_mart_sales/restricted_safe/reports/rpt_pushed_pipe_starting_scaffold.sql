{{ simple_cte([
    ('dim_date', 'dim_date'),
    ('mart_crm_opportunity_daily_snapshot', 'mart_crm_opportunity_daily_snapshot'),
]) }},

-- spine
fourth_day AS (
  SELECT DISTINCT
    dim_date.first_day_of_fiscal_quarter               AS snapshot_fiscal_quarter_date,
    fiscal_quarter_name_fy                             AS snapshot_fiscal_quarter_name_fy,
    dim_crm_current_account_set_hierarchy_sk,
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
    report_role_level_4,
    report_role_level_1,
    4                                                  AS snapshot_day_of_fiscal_quarter,
    'fourth day'                                       AS source
  FROM mart_crm_opportunity_daily_snapshot
  LEFT JOIN dim_date
    ON mart_crm_opportunity_daily_snapshot.snapshot_date = dim_date.date_actual
  WHERE (DIM_DATE.fiscal_year = dim_date.CURRENT_FISCAL_YEAR
             OR DIM_DATE.fiscal_year = dim_date.CURRENT_FISCAL_YEAR-1)
    AND is_eligible_open_pipeline = TRUE -- is eligible open pipe
    AND snapshot_fiscal_quarter_date = close_fiscal_quarter_date --is closing this snapshot quarter on day 4
    AND close_fiscal_quarter_date IS NOT NULL -- has a close date
    AND day_of_fiscal_quarter_normalised = 4 -- is four days after first day of quarter
    AND close_fiscal_quarter_date IS NOT NULL -- has a close date

),

-- this just filters down mart_crm_opportunity
base AS (
  SELECT DISTINCT
    dim_date.first_day_of_fiscal_quarter               AS snapshot_fiscal_quarter_date,
    fiscal_quarter_name_fy                             AS snapshot_fiscal_quarter_name_fy,
    dim_crm_current_account_set_hierarchy_sk,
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

    report_role_level_4,
    report_role_level_1,
    day_of_fiscal_quarter_normalised                   AS snapshot_day_of_fiscal_quarter,
    'base'                                             AS source
  FROM mart_crm_opportunity_daily_snapshot
  LEFT JOIN dim_date
    ON mart_crm_opportunity_daily_snapshot.snapshot_date = dim_date.date_actual
  WHERE (DIM_DATE.fiscal_year = dim_date.CURRENT_FISCAL_YEAR
             OR DIM_DATE.fiscal_year = dim_date.CURRENT_FISCAL_YEAR-1)
    AND (
      snapshot_date = last_day_of_fiscal_quarter -- last day of quarter
      OR day_of_fiscal_quarter_normalised = 4  --)-- fourth day of quarter)
      OR (snapshot_day_of_fiscal_quarter % 5 = 0) -- days that are multiple of 5
    )   
),

day_ninety_four AS (
  SELECT DISTINCT
    dim_date.first_day_of_fiscal_quarter               AS snapshot_fiscal_quarter_date,
    fiscal_quarter_name_fy                             AS snapshot_fiscal_quarter_name_fy,
    dim_crm_current_account_set_hierarchy_sk,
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
    report_role_level_4,
    report_role_level_1,
    day_of_fiscal_quarter_normalised                   AS snapshot_day_of_fiscal_quarter,
    'day 94'                                           AS source
  FROM base
  LEFT JOIN dim_date
    ON base.snapshot_fiscal_quarter_date = DATEADD('month', 3, date_actual)
  WHERE snapshot_day_of_fiscal_quarter = 4 -- creates day 94
),

unioned AS (
  SELECT *
  FROM fourth_day

  UNION ALL

  SELECT *
  FROM base

  UNION ALL

  SELECT *
  FROM day_ninety_four

)

SELECT *
FROM unioned
