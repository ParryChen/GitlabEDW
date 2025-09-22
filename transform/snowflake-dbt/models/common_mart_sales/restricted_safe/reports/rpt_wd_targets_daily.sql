with prep_date AS (

    SELECT *
    FROM "PROD".common_prep.prep_date)

, targets_fy as
    (select
      geo
     , first_day_of_fiscal_year
      , SUM(target) as booked_target_fy
    from prod.legacy.sheetload_static_targets_web_direct_fy26 targets
    LEFT JOIN prod.COMMON.DIM_DATE
    ON targets.fiscal_quarter_start_date = dim_date.DATE_ACTUAL
    group by 1,2)

, targets_daily_year AS (

    SELECT
      prep_date.fiscal_year,
      prep_date.date_day                                                                AS target_date,
      prep_date.date_id                                                                 AS target_date_id,
      DATEADD('day', 1, target_date)                                                    AS report_target_date,
      geo,
      booked_target_fy/365                                   AS daily_allocated_target_year
      from targets_fy
      INNER JOIN prep_date
      ON targets_fy.first_day_of_fiscal_year = prep_date.FIRST_DAY_OF_FISCAL_YEAR)

, targets_fq as
    (select
        time_period -- fiscal quarter name
        , targets.fiscal_quarter_start_date
--         , dim_date.FISCAL_YEAR
        , geo
        , SUM(target) as booked_target_fq
     ,MIN(fiscal_quarter_start_date) as first_day_of_fiscal_year
    from prod.legacy.sheetload_static_targets_web_direct_fy26 targets
--     left join prod.COMMON.DIM_DATE
--     on targets.fiscal_quarter_start_date = dim_date.DATE_ACTUAL
    group by 1,2,3)

, targets_daily_quarter AS (

    SELECT
      prep_date.fiscal_quarter_name_fy,
      prep_date.FISCAL_YEAR,
      prep_date.date_day                                                                AS target_date,
      prep_date.date_id                                                                 AS target_date_id,
      DATEADD('day', 1, target_date)                                                    AS report_target_date,
      DATEDIFF('day', targets_fq.fiscal_quarter_start_date, prep_date.last_day_of_month) + 1
                                                                                        AS days_of_month,
      geo,
      booked_target_fq/DAYS_IN_FISCAL_QUARTER_COUNT                                      AS daily_allocated_target
      from targets_fq
      INNER JOIN prep_date
      ON targets_fq.fiscal_quarter_start_date = prep_date.FIRST_DAY_OF_FISCAL_QUARTER)

-- we need to split the quarterly target into 3 months
, targets_month as (
    select
        time_period, --fiscal quarter name
        targets_fq.fiscal_quarter_start_date,
        geo,
        -- Divide quarterly target by 3 to get a flat monthly target
        SUM(booked_target_fq) / 3 as booked_target_month,
        -- Generate the first day of each month in the quarter
        DATEADD(month, 0, fiscal_quarter_start_date) as first_month_of_quarter,
        DATEADD(month, 1, fiscal_quarter_start_date) as second_month_of_quarter,
        DATEADD(month, 2, fiscal_quarter_start_date) as third_month_of_quarter
    from targets_fq
    group by 1, 2, 3
)

, targets_month_flattened as (
    -- First month of quarter
    select
        time_period,
        first_month_of_quarter as first_day_of_month,
        geo,
        booked_target_month
    from targets_month

    UNION ALL

    -- Second month of quarter
    select
        time_period,
        second_month_of_quarter as first_day_of_month,
        geo,
        booked_target_month
    from targets_month

    UNION ALL

    -- Third month of quarter
    select
        time_period,
        third_month_of_quarter as first_day_of_month,
        geo,
        booked_target_month
    from targets_month
)

, targets_daily_month AS (

    SELECT
      targets_month_flattened.first_day_of_month,
      prep_date.fiscal_quarter_name_fy,
      prep_date.FISCAL_YEAR,
      prep_date.date_day                                                                AS target_date,
      prep_date.date_id                                                                 AS target_date_id,
      DATEADD('day', 1, target_date)                                                    AS report_target_date,
      DATEDIFF('day', targets_month_flattened.first_day_of_month, prep_date.last_day_of_month) + 1
                                                                                        AS days_of_month,
      geo,
      booked_target_month/days_of_month                                                 AS daily_allocated_target
      from targets_month_flattened
      INNER JOIN prep_date
      ON targets_month_flattened.first_day_of_month = prep_date.FIRST_DAY_OF_MONTH)


, period_to_date AS (

    select
        scaffold.fiscal_quarter_name_fy
         ,scaffold.target_date
         ,prep_date.day_of_fiscal_quarter
         ,scaffold.geo
         , targets_daily_quarter.daily_allocated_target
         ,targets_fy.booked_target_fy
         ,targets_fq.booked_target_fq
         ,targets_daily_year.daily_allocated_target_year
         ,monthly_targets.booked_target_month
         -- need to add mtd
         ,current_year.first_day_of_fiscal_quarter AS fiscal_quarter_date
        , SUM(COALESCE(targets_daily_quarter.daily_allocated_target, 0)) OVER (
            PARTITION BY scaffold.fiscal_quarter_name_fy,
                         scaffold.geo
                ORDER BY scaffold.target_date
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
            AS qtd_new_logo_target
        ,SUM(COALESCE(targets_daily_year.daily_allocated_target_year, 0)) OVER (
            PARTITION BY scaffold.fiscal_year,
                         scaffold.geo
                ORDER BY scaffold.target_date
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
            AS ytd_new_logo_target
    from targets_daily_quarter AS scaffold
    left join prep_date on scaffold.target_date = prep_date.date_day
    left join targets_daily_quarter on scaffold.target_date = targets_daily_quarter.target_date
        and scaffold.geo = targets_daily_quarter.geo
    left join targets_fy on scaffold.geo = targets_fy.geo
        and prep_date.first_day_of_fiscal_year = targets_daily_quarter.target_date
    left join targets_fq on scaffold.fiscal_quarter_name_fy = targets_fq.time_period
        and prep_date.first_day_of_fiscal_quarter = targets_daily_quarter.target_date
        and scaffold.geo = targets_fq.geo
    left join targets_daily_year on scaffold.target_date = targets_daily_year.target_date
        and scaffold.geo = targets_daily_year.geo
    -- Add join to monthly targets
    left join targets_month_flattened as monthly_targets
        on prep_date.first_day_of_month = monthly_targets.first_day_of_month
        and scaffold.geo = monthly_targets.geo
    LEFT JOIN PROD.COMMON.DIM_DATE as current_year
        ON scaffold.target_date = current_year.date_actual
)

, final AS (
SELECT
    period_to_date.fiscal_quarter_name_fy,
    period_to_date.target_date,
    period_to_date.day_of_fiscal_quarter,
    period_to_date.geo,
    period_to_date.daily_allocated_target,
    period_to_date.booked_target_fy,
    period_to_date.booked_target_fq,
    -- Add monthly target to final output
    period_to_date.booked_target_month,
    period_to_date.daily_allocated_target_year,
    period_to_date.fiscal_quarter_date,
    period_to_date.qtd_new_logo_target,
    period_to_date.ytd_new_logo_target,
    current_year.DAY_OF_FISCAL_YEAR,
    current_year.FISCAL_YEAR,
    current_year.current_date_actual,
    current_year.CURRENT_FIRST_DAY_OF_FISCAL_QUARTER AS current_fiscal_quarter_date,
    DATEADD('day',-1,current_year.CURRENT_FIRST_DAY_OF_FISCAL_QUARTER) AS current_last_day_of_prior_fq,
    current_year.current_day_of_month,
    current_year.current_day_of_fiscal_quarter_normalised,
    current_year.current_day_of_fiscal_year
FROM period_to_date
LEFT JOIN PROD.COMMON.DIM_DATE as current_year
ON period_to_date.target_date = current_year.date_actual
LEFT JOIN prod.COMMON.DIM_DATE as prior_year
ON current_year.CURRENT_DATE_ACTUAL = DATEADD('month',12,prior_year.DATE_ACTUAL) )

SELECT * 
FROM final