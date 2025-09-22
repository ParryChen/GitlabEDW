WITH prep_date AS (

  SELECT *
  FROM "PROD".common_prep.prep_date
),

targets_fy AS (
  SELECT
    geo,
    first_day_of_fiscal_year,
    SUM(target) AS booked_target_fy
  FROM prod.legacy.sheetload_static_targets_web_direct_fy26 AS targets
  LEFT JOIN prod.common.dim_date
    ON targets.fiscal_quarter_start_date = dim_date.date_actual
  GROUP BY 1, 2
),

targets_daily_year AS (

  SELECT
    prep_date.fiscal_year,
    prep_date.date_day             AS target_date,
    prep_date.date_id              AS target_date_id,
    DATEADD('day', 1, target_date) AS report_target_date,
    geo,
    booked_target_fy / 365         AS daily_allocated_target_year
  FROM targets_fy
  INNER JOIN prep_date
    ON targets_fy.first_day_of_fiscal_year = prep_date.first_day_of_fiscal_year
),

targets_fq AS (
  SELECT
    targets.time_period, -- fiscal quarter name
    targets.fiscal_quarter_start_date,
    --         , dim_date.FISCAL_YEAR
    targets.geo,
    SUM(targets.target)                    AS booked_target_fq,
    MIN(targets.fiscal_quarter_start_date) AS first_day_of_fiscal_year
  FROM prod.legacy.sheetload_static_targets_web_direct_fy26 AS targets
  --     left join prod.COMMON.DIM_DATE
  --     on targets.fiscal_quarter_start_date = dim_date.DATE_ACTUAL
  GROUP BY 1, 2, 3
),

targets_daily_quarter AS (

  SELECT
    prep_date.fiscal_quarter_name_fy,
    prep_date.fiscal_year,
    prep_date.date_day                                                                     AS target_date,
    prep_date.date_id                                                                      AS target_date_id,
    DATEADD('day', 1, target_date)                                                         AS report_target_date,
    DATEDIFF('day', targets_fq.fiscal_quarter_start_date, prep_date.last_day_of_month) + 1
      AS days_of_month,
    geo,
    booked_target_fq / days_in_fiscal_quarter_count                                        AS daily_allocated_target
  FROM targets_fq
  INNER JOIN prep_date
    ON targets_fq.fiscal_quarter_start_date = prep_date.first_day_of_fiscal_quarter
),

-- we need to split the quarterly target into 3 months
targets_month AS (
  SELECT
    targets_fq.time_period as fiscal_quarter_name_fy,
    targets_fq.fiscal_quarter_start_date,
    targets_fq.geo,
    -- Divide quarterly target by 3 to get a flat monthly target
    SUM(targets_fq.booked_target_fq) / 3                    AS booked_target_month,
    -- Generate the first day of each month in the quarter
    DATEADD(MONTH, 0, targets_fq.fiscal_quarter_start_date) AS first_month_of_quarter,
    DATEADD(MONTH, 1, targets_fq.fiscal_quarter_start_date) AS second_month_of_quarter,
    DATEADD(MONTH, 2, targets_fq.fiscal_quarter_start_date) AS third_month_of_quarter
  FROM targets_fq
  GROUP BY 1, 2, 3
),

targets_month_flattened AS (
  -- First month of quarter
  SELECT
    first_month_of_quarter AS first_day_of_month,
    fiscal_quarter_name_fy,
    geo,
    booked_target_month
  FROM targets_month

  UNION ALL

  -- Second month of quarter
  SELECT
    second_month_of_quarter AS first_day_of_month,
    fiscal_quarter_name_fy,
    geo,
    booked_target_month
  FROM targets_month

  UNION ALL

  -- Third month of quarter
  SELECT
    third_month_of_quarter AS first_day_of_month,
    fiscal_quarter_name_fy,
    geo,
    booked_target_month
  FROM targets_month
),

targets_daily_month AS (

  SELECT
    targets_month_flattened.first_day_of_month,
    prep_date.fiscal_quarter_name_fy,
    prep_date.fiscal_year,
    prep_date.date_day                                                                           AS target_date,
    prep_date.date_id                                                                            AS target_date_id,
    DATEADD('day', 1, target_date)                                                               AS report_target_date,
    DATEDIFF('day', targets_month_flattened.first_day_of_month, prep_date.last_day_of_month) + 1
      AS days_of_month,
    geo,
    booked_target_month / days_of_month                                                          AS daily_allocated_target
  FROM targets_month_flattened
  INNER JOIN prep_date
    ON targets_month_flattened.first_day_of_month = prep_date.first_day_of_month
),


period_to_date AS (
-- I need a daily target which increments each day - so 5 day 1, 10 day 2, 15 day 3, etc. For each period.
  SELECT
    scaffold.fiscal_quarter_name_fy,
    scaffold.target_date,
    prep_date.day_of_fiscal_quarter,
    scaffold.geo,
    targets_daily_quarter.daily_allocated_target,
    targets_fy.booked_target_fy,
    targets_fq.booked_target_fq,
    targets_daily_year.daily_allocated_target_year,
    monthly_targets.booked_target_month,
    -- need to add mtd
    current_year.first_day_of_fiscal_quarter AS fiscal_quarter_date,
    SUM(COALESCE(targets_daily_quarter.daily_allocated_target, 0))
      OVER (
        PARTITION BY
          scaffold.fiscal_quarter_name_fy,
          scaffold.geo
        ORDER BY scaffold.target_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
      )
      AS qtd_new_logo_target,
    SUM(COALESCE(targets_daily_year.daily_allocated_target_year, 0))
      OVER (
        PARTITION BY
          scaffold.fiscal_year,
          scaffold.geo
        ORDER BY scaffold.target_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
      )
      AS ytd_new_logo_target
  FROM targets_daily_quarter AS scaffold
  LEFT JOIN prep_date ON scaffold.target_date = prep_date.date_day
  LEFT JOIN targets_daily_quarter
    ON scaffold.target_date = targets_daily_quarter.target_date
      AND scaffold.geo = targets_daily_quarter.geo
  LEFT JOIN targets_fy
    ON scaffold.geo = targets_fy.geo
      AND prep_date.first_day_of_fiscal_year = targets_daily_quarter.target_date
  LEFT JOIN targets_fq
    ON scaffold.fiscal_quarter_name_fy = targets_fq.time_period
      AND prep_date.first_day_of_fiscal_quarter = targets_daily_quarter.target_date
      AND scaffold.geo = targets_fq.geo
  LEFT JOIN targets_daily_year
    ON scaffold.target_date = targets_daily_year.target_date
      AND scaffold.geo = targets_daily_year.geo
  -- Add join to monthly targets
  LEFT JOIN targets_month_flattened AS monthly_targets
    ON prep_date.first_day_of_month = monthly_targets.first_day_of_month
      AND scaffold.geo = monthly_targets.geo
  LEFT JOIN prod.common.dim_date AS current_year
    ON scaffold.target_date = current_year.date_actual
),

final AS (
  SELECT
    period_to_date.fiscal_quarter_name_fy,
    period_to_date.target_date,
    period_to_date.day_of_fiscal_quarter,
    period_to_date.geo,
    period_to_date.daily_allocated_target,
    period_to_date.booked_target_fy,
    period_to_date.booked_target_fq,
    -- Add month to date and monthly target to final output
    period_to_date.booked_target_month,
    period_to_date.daily_allocated_target_year,
    period_to_date.fiscal_quarter_date,
    period_to_date.qtd_new_logo_target,
    period_to_date.ytd_new_logo_target,
    current_year.day_of_fiscal_year,
    current_year.fiscal_year,
    current_year.current_date_actual,
    current_year.current_first_day_of_fiscal_quarter                     AS current_fiscal_quarter_date,
    DATEADD('day', -1, current_year.current_first_day_of_fiscal_quarter) AS current_last_day_of_prior_fq,
    current_year.current_day_of_month,
    current_year.current_day_of_fiscal_quarter_normalised,
    current_year.current_day_of_fiscal_year
  FROM period_to_date
  LEFT JOIN prod.common.dim_date AS current_year
    ON period_to_date.target_date = current_year.date_actual
  LEFT JOIN prod.common.dim_date AS prior_year
    ON current_year.current_date_actual = DATEADD('month', 12, prior_year.date_actual)
)

SELECT *
FROM final
