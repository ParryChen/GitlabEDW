WITH dim_date AS (

  SELECT *
  FROM prod.common.dim_date
),

sheetload_static_targets_web_direct_fy26 AS (

  SELECT * 
  FROM prod.legacy.sheetload_static_targets_web_direct_fy26

),

targets_fy AS (

  SELECT
    geo,
    first_day_of_fiscal_year,
    SUM(target) AS booked_target_fy
  FROM sheetload_static_targets_web_direct_fy26 AS targets
  LEFT JOIN dim_date
    ON targets.fiscal_quarter_start_date = dim_date.date_actual
  GROUP BY 1,2

),

targets_daily_year AS (

  SELECT
    dim_date.fiscal_year,
    dim_date.date_day             AS target_date,
    dim_date.date_id              AS target_date_id,
    DATEADD('day', 1, target_date) AS report_target_date,
    geo,
    booked_target_fy / 365         AS daily_allocated_target_year
  FROM targets_fy
  INNER JOIN dim_date
    ON targets_fy.first_day_of_fiscal_year = dim_date.first_day_of_fiscal_year
),

targets_fq AS (

  SELECT
    targets.time_period, -- fiscal quarter name
    targets.fiscal_quarter_start_date,
    targets.geo,
    SUM(targets.target)                    AS booked_target_fq,
    MIN(targets.fiscal_quarter_start_date) AS first_day_of_fiscal_year
  FROM sheetload_static_targets_web_direct_fy26 AS targets
  GROUP BY 1,2,3
),

targets_daily_quarter AS (

  SELECT
    dim_date.fiscal_quarter_name_fy,
    dim_date.fiscal_year,
    dim_date.date_day                                                                     AS target_date,
    dim_date.date_id                                                                      AS target_date_id,
    DATEADD('day', 1, target_date)                                                        AS report_target_date,
    DATEDIFF('day', targets_fq.fiscal_quarter_start_date, dim_date.last_day_of_month) + 1
      AS days_of_month,
    geo,

    -- name change from daily_allocated_target to daily_allocated_target_quarter
    booked_target_fq / days_in_fiscal_quarter_count                                       AS daily_allocated_target_quarter
  FROM targets_fq
  INNER JOIN dim_date
    ON targets_fq.fiscal_quarter_start_date = dim_date.first_day_of_fiscal_quarter
),

targets_month_flattened AS (

  SELECT
    DATEADD('month', month_offset.value, targets_fq.fiscal_quarter_start_date) AS first_day_of_month, 
    targets_fq.time_period AS fiscal_quarter_name_fy,
    targets_fq.geo,
    targets_fq.booked_target_fq / 3 AS booked_target_month
  FROM targets_fq
  CROSS JOIN (
    SELECT 0 AS value
    UNION ALL
    SELECT 1
    UNION ALL
    SELECT 2
  ) AS month_offset

),

targets_week_flattened AS (

  -- Calculate weekly target by summing daily targets for each week
  SELECT
    dim_date.first_day_of_week,
    --dim_date.fiscal_quarter_name_fy, -- not adding fiscal quarter in the group by as there are weeks that span 2 quarters
    targets_daily_quarter.geo,
    SUM(targets_daily_quarter.daily_allocated_target_quarter) AS booked_target_week
  FROM targets_daily_quarter
  INNER JOIN dim_date
    ON targets_daily_quarter.target_date = dim_date.date_day
  GROUP BY 1,2

),

targets_daily_month AS (

  SELECT
    targets_month_flattened.first_day_of_month,
    dim_date.fiscal_quarter_name_fy,
    dim_date.fiscal_year,
    dim_date.date_day                                                                           AS target_date,
    dim_date.date_id                                                                            AS target_date_id,
    DATEADD('day', 1, target_date)                                                              AS report_target_date,
    DATEDIFF('day', targets_month_flattened.first_day_of_month, dim_date.last_day_of_month) + 1
      AS days_of_month,
    geo,
    -- name change from daily_allocated_target to daily_allocated_target_month
    booked_target_month / days_of_month                                                         AS daily_allocated_target_month
  FROM targets_month_flattened
  INNER JOIN dim_date
    ON targets_month_flattened.first_day_of_month = dim_date.first_day_of_month
),

period_to_date AS (

-- I need a daily target which increments each day - so 5 day 1, 10 day 2, 15 day 3, etc. For each period.
  SELECT
    scaffold.fiscal_quarter_name_fy,
    scaffold.target_date,
    dim_date.day_of_fiscal_quarter,
    dim_date.first_day_of_week,
    dim_date.first_day_of_month,
    scaffold.geo,
    targets_daily_quarter.daily_allocated_target_quarter,
    targets_fy.booked_target_fy,
    targets_fq.booked_target_fq,
    targets_daily_year.daily_allocated_target_year,
    monthly_targets.booked_target_month,
    weekly_targets.booked_target_week,
    targets_daily_month.daily_allocated_target_month,
    current_year.first_day_of_fiscal_quarter AS fiscal_quarter_date,
    SUM(COALESCE(targets_daily_month.daily_allocated_target_month, 0))
     OVER (
       PARTITION BY
         dim_date.first_day_of_month,
         scaffold.geo
       ORDER BY scaffold.target_date
       ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
     )                                                  AS mtd_new_logo_target,
    SUM(COALESCE(targets_daily_quarter.daily_allocated_target_quarter, 0))
      OVER (
        PARTITION BY
          scaffold.fiscal_quarter_name_fy,
          scaffold.geo
        ORDER BY scaffold.target_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
      )                                                 AS qtd_new_logo_target,
    SUM(COALESCE(targets_daily_year.daily_allocated_target_year, 0))
      OVER (
        PARTITION BY
          scaffold.fiscal_year,
          scaffold.geo
        ORDER BY scaffold.target_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
      )                                                 AS ytd_new_logo_target
  FROM targets_daily_quarter AS scaffold
  LEFT JOIN dim_date 
    ON scaffold.target_date = dim_date.date_day
  LEFT JOIN targets_daily_quarter
    ON scaffold.target_date = targets_daily_quarter.target_date
      AND scaffold.geo = targets_daily_quarter.geo
  LEFT JOIN targets_daily_month
    ON scaffold.target_date = targets_daily_month.target_date
      AND scaffold.geo = targets_daily_month.geo
  LEFT JOIN targets_fy
    ON scaffold.geo = targets_fy.geo
      -- updated join condition to populate booked_target_fy every day, not just the first day of fiscal year
      -- AND dim_date.first_day_of_fiscal_year = targets_daily_quarter.target_date
      AND dim_date.first_day_of_fiscal_year = targets_fy.first_day_of_fiscal_year
  LEFT JOIN targets_fq
    ON scaffold.fiscal_quarter_name_fy = targets_fq.time_period
      -- updated join condition to populate booked_target_fq every day, not just the first day of fiscal quarter
      -- AND dim_date.first_day_of_fiscal_quarter = targets_daily_quarter.target_date
      AND scaffold.fiscal_quarter_name_fy = targets_fq.time_period
      AND scaffold.geo = targets_fq.geo
  LEFT JOIN targets_daily_year
    ON scaffold.target_date = targets_daily_year.target_date
      AND scaffold.geo = targets_daily_year.geo
  LEFT JOIN targets_month_flattened AS monthly_targets
    ON dim_date.first_day_of_month = monthly_targets.first_day_of_month
      AND scaffold.geo = monthly_targets.geo
  LEFT JOIN targets_week_flattened AS weekly_targets
    ON dim_date.first_day_of_week = weekly_targets.first_day_of_week
    --AND scaffold.fiscal_quarter_name_fy = weekly_targets.fiscal_quarter_name_fy
    AND scaffold.geo = weekly_targets.geo
  LEFT JOIN dim_date AS current_year
    ON scaffold.target_date = current_year.date_actual
),

final AS (
  SELECT
    period_to_date.fiscal_quarter_name_fy,
    period_to_date.target_date,
    period_to_date.day_of_fiscal_quarter,
    period_to_date.fiscal_quarter_date,
    period_to_date.first_day_of_week,
    period_to_date.geo,

    period_to_date.daily_allocated_target_year,
    period_to_date.daily_allocated_target_quarter,
    period_to_date.daily_allocated_target_month,

    period_to_date.booked_target_fy,
    period_to_date.booked_target_fq,
    period_to_date.booked_target_month,
    period_to_date.booked_target_week,

    period_to_date.ytd_new_logo_target,
    period_to_date.qtd_new_logo_target,
    period_to_date.mtd_new_logo_target,

    current_year.day_of_fiscal_year,
    current_year.fiscal_year,
    current_year.current_date_actual,
    current_year.current_first_day_of_fiscal_quarter                     AS current_fiscal_quarter_date,
    DATEADD('day', -1, current_year.current_first_day_of_fiscal_quarter) AS current_last_day_of_prior_fq,
    current_year.current_day_of_month,
    current_year.current_day_of_fiscal_quarter_normalised,
    current_year.current_day_of_fiscal_year
  FROM period_to_date
  LEFT JOIN dim_date AS current_year
    ON period_to_date.target_date = current_year.date_actual
  LEFT JOIN dim_date AS prior_year
    ON current_year.current_date_actual = DATEADD('month', 12, prior_year.date_actual)
)

SELECT *
FROM final
