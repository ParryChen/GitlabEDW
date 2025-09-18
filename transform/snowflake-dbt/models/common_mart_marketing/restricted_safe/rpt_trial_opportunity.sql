
WITH targets AS (
  SELECT
    dim_order_type_id,
    dim_sales_qualified_source_id,
    targets.dim_crm_user_hierarchy_sk,
    target_date_id,
    SUM(new_logos_daily_allocated_target)                          AS new_logos_daily_allocated_target,
    SUM(new_logos_quarterly_allocated_target)                      AS new_logos_quarterly_allocated_target,
    SUM(new_logos_yearly_allocated_target)                         AS new_logos_yearly_allocated_target,
    SUM(new_logos_quarter_to_date_allocated_target)                AS new_logos_quarter_to_date_allocated_target,
    SUM(new_logos_year_to_date_allocated_target)                   AS new_logos_year_to_date_allocated_target,
  FROM "PROD".restricted_safe_common.fct_sales_funnel_target_pivoted AS targets
  LEFT JOIN "PROD".common.dim_crm_user_hierarchy AS user
    ON targets.dim_crm_user_hierarchy_sk = user.dim_crm_user_hierarchy_sk
  WHERE dim_order_type_id = 'afc8fe87cec7435c0e7d6098d6ed1bb1' -- = 1. New - First Order
  GROUP BY 1, 2, 3, 4

), fo_targets_scaffold as (
  SELECT
    scaffold.date_actual,
    scaffold.day_of_fiscal_quarter,
    scaffold.day_of_fiscal_year,
    scaffold.fiscal_quarter_name_fy,
    scaffold.fiscal_year,
    scaffold.first_day_of_month,
    dim_date.first_day_of_week,
    scaffold.crm_user_role_level_1,
    scaffold.crm_user_role_level_2,
    scaffold.sales_qualified_source_name,
    scaffold.order_type_name,
    targets.new_logos_daily_allocated_target,
    targets.new_logos_quarterly_allocated_target,
    targets.new_logos_yearly_allocated_target,
    targets.new_logos_quarter_to_date_allocated_target,
    targets.new_logos_year_to_date_allocated_target
  FROM "PROD".restricted_safe_common_mart_sales.rpt_gtm_scaffold AS scaffold
  LEFT JOIN targets
    ON scaffold.date_id = targets.target_date_id
      AND scaffold.dim_order_type_id = targets.dim_order_type_id
      AND scaffold.dim_sales_qualified_source_id = targets.dim_sales_qualified_source_id
      AND scaffold.dim_crm_current_account_set_hierarchy_sk = targets.dim_crm_user_hierarchy_sk
  LEFT JOIN prod.common.dim_date
    ON dim_date.date_actual = scaffold.date_actual
)

-- , days_in_quarter as (
--   SELECT fiscal_quarter_name_fy, COUNT(DISTINCT date_day) as total_days_in_quarter
--   FROM prod.common.dim_date
--   GROUP BY 1
--     )

, days_in_month as (
  SELECT first_day_of_month, DAYS_IN_MONTH_COUNT as days_in_month
  FROM prod.common.dim_date
    )

-- begin union ctes
, closed_won_targets as (

    SELECT
        fo_targets_scaffold.date_actual,
        fo_targets_scaffold.first_day_of_week,
        fo_targets_scaffold.first_day_of_month        as month_year,
        fo_targets_scaffold.fiscal_quarter_name_fy    as fiscal_quarter_name,
        fo_targets_scaffold.fiscal_year,
        null                      as signup_month,
        null                      as signup_fiscal_quarter,
        null                      as trial_mature_month,
        null                      as trial_mature_fiscal_quarter,
        case
          when fo_targets_scaffold.fiscal_year <= 2025 and crm_user_role_level_1 IN ('AMER', 'EMEA', 'APJ')
            then true
          when fo_targets_scaffold.fiscal_year >= 2026 and
            (crm_user_role_level_1 IN ('AMER', 'EMEA', 'APJ') or crm_user_role_level_2 = 'SMB_BASE')
            then true
          else false
          end is_mid_market_plus,
        CASE WHEN crm_user_role_level_1 = 'SMB' THEN TRUE ELSE FALSE END as smb_flag,
        sales_qualified_source_name,
          CASE
            WHEN SALES_QUALIFIED_SOURCE_NAME = 'Web Direct Generated' THEN 'Web Direct'
            ELSE 'Sales Assisted'
            END as web_direct_or_sales_assisted,
        crm_user_role_level_1     as role_level_1,
        null                      as delivery_type,
        null                      as trials,
        null                      as trial_goal,
        null                      as valuable_trials,
        null                      as valuable_trials_goal,
        null                      as paying_signup_from_trial,
        null                      as activations,
        null                      as activations_goal,
        null                      as free_signups,
        null                      as new_logo_deals,
        sum(new_logos_daily_allocated_target) as new_logo_target,
        SUM(new_logos_quarter_to_date_allocated_target) as new_logo_target_qtd,
        SUM(new_logos_year_to_date_allocated_target)    as new_logo_target_ytd
    FROM fo_targets_scaffold
    INNER join prod.common.dim_date
      ON dim_date.date_actual = fo_targets_scaffold.date_actual
    INNER JOIN days_in_month
      ON fo_targets_scaffold.first_day_of_month = days_in_month.first_day_of_month
    WHERE fo_targets_scaffold.DATE_ACTUAL > '2025-02-01'
    GROUP BY ALL
    )

, closed_won_opps as (

    SELECT
      date_actual,
      first_day_of_week,
      close_month               as month_year,
      close_fiscal_quarter_name as fiscal_quarter_name,
      close_fiscal_year         AS fiscal_year,
      null                      as signup_month,
      null                      as signup_fiscal_quarter,
      null                      as trial_mature_month,
      null                      as trial_mature_fiscal_quarter,
      is_mid_market_plus,
      CASE WHEN REPORT_ROLE_LEVEL_1 = 'SMB' THEN TRUE ELSE FALSE END as smb_flag,
      sales_qualified_source_name,
      CASE
        WHEN SALES_QUALIFIED_SOURCE_NAME = 'Web Direct Generated' THEN 'Web Direct'
        ELSE 'Sales Assisted'
        END as web_direct_or_sales_assisted,
      report_role_level_1       as role_level_1,
      null                      as delivery_type,
      null                      as trials,
      null                      as trial_goal,
      null                      as valuable_trials,
      null                      as valuable_trials_goal,
      null                      as paying_signup_from_trial,
      null                      as activations,
      null                      as activations_goal,
      null                      as free_signups,
      SUM(new_logo_count)       as new_logo_deals,
      null                      as new_logo_target,
      null                      as new_logo_target_qtd,
      null                      as new_logo_target_ytd
  from prod.restricted_safe_common_mart_sales.mart_crm_opportunity
    join prod.common.dim_date
      on dim_date.date_actual = mart_crm_opportunity.close_date
    join days_in_month
      on mart_crm_opportunity.close_month = days_in_month.first_day_of_month
  WHERE 1=1
      and is_booked_net_arr
      and close_date >= '2024-02-01'
  GROUP BY 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20
    )

   , targets_fq as
    (select
      geo
      ,first_day_of_fiscal_year
      ,FISCAL_QUARTER_NAME_FY
      ,FIRST_DAY_OF_FISCAL_QUARTER
      , SUM(target) as booked_target_fq
    from prod.legacy.sheetload_static_targets_web_direct_fy26 targets
    left join prod.COMMON.DIM_DATE
    on targets.fiscal_quarter_start_date = dim_date.DATE_ACTUAL
    group by 1,2,3,4)

-- , targets_fq as
--     (select
--         time_period
--         , targets.fiscal_quarter_start_date
-- --         , dim_date.FISCAL_YEAR
--         , geo
--         , UPPER(segment) AS segment
--         , SUM(target) as booked_target_fq -- full fq target
--      ,MIN(fiscal_quarter_start_date) as first_day_of_fiscal_year
--     from prod.legacy.sheetload_static_targets_web_direct_fy26 targets
-- --     left join prod.COMMON.DIM_DATE
-- --     on targets.fiscal_quarter_start_date = dim_date.DATE_ACTUAL
--     group by 1,2,3,4)

, prep_date AS (

    SELECT *
    FROM "PROD".common_prep.prep_date)

-- , targets_daily_quarter AS (
--
--     SELECT
--       prep_date.fiscal_quarter_name_fy,
--       prep_date.FISCAL_YEAR,
--       prep_date.date_day                                                                AS target_date,
--       prep_date.date_id                                                                 AS target_date_id,
--       DATEADD('day', 1, target_date)                                                    AS report_target_date,
--       DATEDIFF('day', targets_fq.fiscal_quarter_start_date, prep_date.last_day_of_month) + 1
--                                                                                         AS days_of_month,
--       geo,

--       segment,
--       booked_target_fq/DAYS_IN_FISCAL_QUARTER_COUNT                                     AS daily_allocated_target -- daily allocated split across the quarter
--       from targets_fq
--       INNER JOIN prep_date
--       ON targets_fq.fiscal_quarter_start_date = prep_date.FIRST_DAY_OF_FISCAL_QUARTER)

, targets_daily_year AS (

    SELECT
      prep_date.fiscal_year,
      prep_date.date_day                                                                AS target_date,
      prep_date.date_id                                                                 AS target_date_id,
      DATEADD('day', 1, target_date)                                                    AS report_target_date,
      geo,
      booked_target_fq / prep_date.DAYS_IN_FISCAL_QUARTER_COUNT                         AS daily_allocated_target_quarter -- daily allocated target split across the year
      from targets_fq
      INNER JOIN prep_date
        ON targets_fq.first_day_of_fiscal_quarter = prep_date.FIRST_DAY_OF_FISCAL_quarter
      )

, closed_won_wd_targets_prep as (
  SELECT

    targets_daily_year.target_date,
    prep_date.first_day_of_week,
    prep_date.first_day_of_month        as month_year,
    prep_date.fiscal_quarter_name_fy,
    targets_daily_year.FISCAL_YEAR,
    true                                as is_mid_market_plus,
    IFF(geo = 'SMB', TRUE, FALSE)       as smb_flag,
    'Web Direct Generated'              as sales_qualified_source_name,
    'Web Direct'                        as web_direct_or_sales_assisted,
    geo                                 as role_level_1,
    SUM(daily_allocated_target_quarter) AS new_logo_target
    from targets_daily_year
    INNER JOIN "PROD".common_prep.prep_date
      ON targets_daily_year.target_date = prep_date.DATE_ACTUAL
    join days_in_month
      on prep_date.first_day_of_month = days_in_month.first_day_of_month
    GROUP BY 1,2,3,4,5,6,7,8,9,10
    )

, closed_won_wd_targets as (
  SELECT

    targets_daily_year.target_date AS date_actual,
    first_day_of_week,
    month_year,
    fiscal_quarter_name_fy,
    targets_daily_year.FISCAL_YEAR,
    null                      as signup_month,
    null                      as signup_fiscal_quarter,
    null                      as trial_mature_month,
    null                      as trial_mature_fiscal_quarter,
    is_mid_market_plus,
    smb_flag,
    sales_qualified_source_name,
    web_direct_or_sales_assisted,
    role_level_1,
    null                      as delivery_type,
    null                      as trials,
    null                      as trial_goal,
    null                      as valuable_trials,
    null                      as valuable_trials_goal,
    null                      as paying_signup_from_trial,
    null                      as activations,
    null                      as activations_goal,
    null                      as free_signups,
    null                      as new_logo_deals,
    new_logo_target,
    SUM(COALESCE(new_logo_target, 0)) OVER (
        PARTITION BY fiscal_quarter_name_fy,
                     role_level_1,
                     sales_qualified_source_name
            ORDER BY target_date
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
        AS qtd_new_logo_target,
    SUM(COALESCE(targets_daily_year.new_logo_target, 0)) OVER (
        PARTITION BY targets_daily_year.FISCAL_YEAR,
                     role_level_1,
                     sales_qualified_source_name
            ORDER BY target_date
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
        AS ytd_new_logo_target
    from closed_won_wd_targets_prep as targets_daily_year
    )

,  ending_union as (
  select
  *
  from
  closed_won_opps

  union all

  select
  *
  from
  closed_won_targets

  union all

  select
  *
  from
  closed_won_wd_targets

)

SELECT
    ending_union.date_actual,
    ending_union.first_day_of_week,
    ending_union.month_year as first_day_of_month,
    ending_union.fiscal_quarter_name,
    ending_union.fiscal_year,
    dim_date.FIRST_DAY_OF_FISCAL_year,
    dim_date.FIRST_DAY_OF_FISCAL_QUARTER,
    ending_union.signup_month,
    ending_union.signup_fiscal_quarter,
    ending_union.trial_mature_month,
    dim_date.current_day_of_fiscal_quarter_normalised,
    dim_date.CURRENT_FISCAL_QUARTER_NAME_FY,
    dim_date.CURRENT_FIRST_DAY_OF_FISCAL_QUARTER,
    dim_date.CURRENT_FIRST_DAY_OF_MONTH,
    dim_date.CURRENT_DAY_OF_FISCAL_YEAR,
    dim_date.current_day_of_month,
    dim_date.current_first_day_of_week,
    IFF(DATEDIFF('day', dim_date.first_day_of_fiscal_quarter, dim_date.date_actual) <= 6,
        dim_date.first_day_of_fiscal_quarter, dim_date.first_day_of_week)                 AS first_day_of_week_modified,
    IFF(DATEDIFF('day', dim_date.current_first_day_of_fiscal_quarter, dim_date.current_date_actual) <= 6,
        dim_date.current_first_day_of_fiscal_quarter, dim_date.current_first_day_of_week) AS current_first_day_of_week_modified,
    dim_date.DAYS_IN_FISCAL_QUARTER_COUNT,
    dim_date.DAYS_IN_MONTH_COUNT,
    current_date - current_first_day_of_week                                              as current_day_of_week,
    ending_union.DATE_ACTUAL - first_day_of_week_modified                                 AS day_of_week,
    dim_date.DAY_OF_MONTH,
    dim_date.DAY_OF_FISCAL_QUARTER_NORMALISED,
    dim_date.DAY_OF_FISCAL_YEAR,
    --data
    ending_union.trial_mature_fiscal_quarter,
    ending_union.is_mid_market_plus,
    ending_union.smb_flag,
    ending_union.sales_qualified_source_name,
    ending_union.web_direct_or_sales_assisted,
    ending_union.role_level_1,
    ending_union.delivery_type,
    ending_union.trials,
    ending_union.trial_goal,
    ending_union.valuable_trials,
    ending_union.valuable_trials_goal,
    ending_union.paying_signup_from_trial,
    ending_union.activations,
    ending_union.activations_goal,
    ending_union.free_signups,
    ending_union.new_logo_deals,
    ending_union.new_logo_target,
    ending_union.new_logo_target_qtd,
    ending_union.new_logo_target_ytd
FROM ending_union
LEFT JOIN prod.common.DIM_DATE
    ON ending_union.DATE_ACTUAL = DIM_DATE.DATE_ACTUAL
WHERE MONTH_YEAR < ' 2026-03-01'
AND FISCAL_QUARTER_NAME_FY = 'FY26-Q2'
ORDER BY DATE_ACTUAL

