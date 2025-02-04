{{ simple_cte([
    ('dim_date', 'dim_date'),
    ('mart_crm_opportunity_daily_snapshot', 'mart_crm_opportunity_daily_snapshot'),
]) }},

-- find all of the opportunities that are open and projected to close as of day 4
fourth_day_flag AS (

  SELECT DISTINCT
    dim_crm_opportunity_id       AS starting_opp_id,
    snapshot_fiscal_quarter_date AS starting_snapshot_fiscal_quarter_date
  FROM mart_crm_opportunity_daily_snapshot
  LEFT JOIN dim_date
    ON mart_crm_opportunity_daily_snapshot.snapshot_date = dim_date.date_actual
  WHERE (
    dim_date.fiscal_year = dim_date.current_fiscal_year
    OR dim_date.fiscal_year = dim_date.current_fiscal_year - 1
  )
  AND is_open = TRUE  -- is open
  AND is_eligible_open_pipeline = TRUE                           -- is eligible open pipe
  AND snapshot_fiscal_quarter_date = close_fiscal_quarter_date    --is closing this snapshot quarter on day 4
  AND close_fiscal_quarter_date IS NOT NULL                       -- has a close date
  AND day_of_fiscal_quarter_normalised = 4              -- is four days after first day of quarter

),

-- this filters down mart_crm_opportunity to the fields we need, which will create the daily snapshot data
base AS (

  SELECT
    dim_crm_opportunity_id,
    opportunity_name,
    snapshot_date,
    close_date,
    close_fiscal_quarter_date,
    snapshot_fiscal_quarter_date,
    fiscal_quarter_name_fy                             AS snapshot_fiscal_quarter_name_fy,

    --      flags
    is_open,
    is_closed,
    is_eligible_open_pipeline,
    fpa_master_bookings_flag,
    is_won,
    is_lost,
    is_stage_3_plus,
    is_stage_4_plus,
    reason_for_loss,
    --      measure
    net_arr,
    --      dimensions
    report_area,
    report_geo,
    report_region,
    sales_qualified_source_name,
    order_type_grouped,
    stage_name,
    deal_path_name,
    product_category,
    last_day_of_fiscal_quarter,
    report_role_level_1,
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
    dim_date.fiscal_year,
    day_of_fiscal_quarter_normalised                   AS snapshot_day_of_fiscal_quarter,
    -- join keys
    dim_crm_current_account_set_hierarchy_sk,
    order_type
  FROM mart_crm_opportunity_daily_snapshot
  LEFT JOIN dim_date
    ON mart_crm_opportunity_daily_snapshot.snapshot_date = dim_date.date_actual
  WHERE (
    dim_date.fiscal_year = dim_date.current_fiscal_year
    OR dim_date.fiscal_year = dim_date.current_fiscal_year - 1
  )
  AND (day_of_fiscal_quarter_normalised >= 4  -- greater than the fourth day of quarter
  )
),

-- here is where we create 'day 94' which is data from the fourth day of next quarter, we need this snapshot day because deals sometimes close on the first few days of the next quarter & get attributed to the prior quarter
day_ninety_four AS (

  SELECT
    dim_crm_opportunity_id,
    opportunity_name,
    snapshot_date,
    close_date,
    close_fiscal_quarter_date,
    dim_date.first_day_of_fiscal_quarter AS snapshot_fiscal_quarter_date,
    dim_date.fiscal_quarter_name_fy      AS snapshot_fiscal_quarter_name_fy,
    is_open,
    is_closed,
    is_eligible_open_pipeline,
    fpa_master_bookings_flag,
    is_won,
    is_lost,
    is_stage_3_plus,
    is_stage_4_plus,
    reason_for_loss,
    net_arr,
    report_area,
    report_geo,
    report_region,
    sales_qualified_source_name,
    order_type_grouped,
    stage_name,
    deal_path_name,
    product_category,
    base.last_day_of_fiscal_quarter,
    report_role_level_1,
    report_role_level_2,
    report_role_level_3,
    dim_date.fiscal_year,
    '94'                                 AS snapshot_day_of_fiscal_quarter,
    -- join keys
    dim_crm_current_account_set_hierarchy_sk,
    order_type
  FROM base
  LEFT JOIN dim_date
    ON base.snapshot_date = DATEADD('month', 3, date_actual)
  WHERE snapshot_day_of_fiscal_quarter = 4 -- creates day 94
),

-- bring together the daily snapshot data with snapshot day 94
unioned AS (

  SELECT *
  FROM base

  UNION ALL

  SELECT *
  FROM day_ninety_four

),

-- add on the movement categories to the daily data
final AS (

  SELECT
    fourth_day_flag.*,
    unioned.*,
    -- movement categories - since we are only looking at opps that were open and predicted to close this quarter, we can use the predicted close quarter on future days to categorize
    CASE
      WHEN close_fiscal_quarter_date > snapshot_fiscal_quarter_date AND is_eligible_open_pipeline THEN 'push'
      WHEN close_fiscal_quarter_date > snapshot_fiscal_quarter_date AND is_won = TRUE THEN 'push'
      WHEN close_fiscal_quarter_date > snapshot_fiscal_quarter_date AND stage_name = '8-Closed Lost' THEN 'push'
      WHEN close_fiscal_quarter_date = snapshot_fiscal_quarter_date AND is_eligible_open_pipeline THEN 'open'
      WHEN close_fiscal_quarter_date = snapshot_fiscal_quarter_date AND is_won = TRUE THEN 'closed won'
      WHEN close_fiscal_quarter_date = snapshot_fiscal_quarter_date AND is_eligible_open_pipeline = FALSE AND is_won != TRUE THEN 'closed lost'
      ELSE 'other'
    END AS movement_categories
  FROM fourth_day_flag
  LEFT JOIN unioned
    ON fourth_day_flag.starting_opp_id = unioned.dim_crm_opportunity_id
      AND fourth_day_flag.starting_snapshot_fiscal_quarter_date = unioned.snapshot_fiscal_quarter_date
  -- this enables us to bring in the current fiscal year information to filter the data
  LEFT JOIN dim_date
    ON unioned.snapshot_date = dim_date.date_actual
  --past two years
  WHERE (
    unioned.fiscal_year = dim_date.current_fiscal_year
    OR unioned.fiscal_year = dim_date.current_fiscal_year - 1
  )
  --filter out irrelevant opps
  AND COALESCE(reason_for_loss, '') NOT IN ('Debook at Renewal', 'Merged into another opportunity')

)

SELECT *
FROM final
