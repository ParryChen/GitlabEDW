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
), days_in_month as (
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
        null                      as valuable_trials,
        null                      as paying_signup_from_trial,
        null                      as activations_from_vs_trial,
        null                      as total_activations,
        null                      as valuable_activations,
        null                      as new_logo_deals,
        sum(new_logos_daily_allocated_target) as new_logo_target,
        current_date - current_first_day_of_week as current_day_of_week,
        days_in_month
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
      null                      as valuable_trials,
      null                      as paying_signup_from_trial,
      null                      as activations_from_vs_trial,
      null                      as total_activations,
      null                      as valuable_activations,
      SUM(new_logo_count)       as new_logo_deals,
      null                      as new_logo_target,
      current_date - current_first_day_of_week as current_day_of_week,
      days_in_month
  from prod.restricted_safe_common_mart_sales.mart_crm_opportunity
    join prod.common.dim_date
      on dim_date.date_actual = mart_crm_opportunity.close_date
    join days_in_month
      on mart_crm_opportunity.close_month = days_in_month.first_day_of_month
  WHERE 1=1
      and is_booked_net_arr
      and close_date >= '2024-02-01'
  GROUP BY all
    )

   -------- annie

   , targets_fy as
    (select
      geo
      , UPPER(segment) as segment
     , first_day_of_fiscal_year
      , SUM(target) as booked_target_fy
    from prod.legacy.sheetload_static_targets_web_direct_fy26 targets
    LEFT JOIN prod.COMMON.DIM_DATE
    ON targets.fiscal_quarter_start_date = dim_date.DATE_ACTUAL
    group by 1,2,3)

, targets_fq as
    (select
        time_period
        , targets.fiscal_quarter_start_date
--         , dim_date.FISCAL_YEAR
        , geo
        , UPPER(segment) AS segment
        , SUM(target) as booked_target_fq -- full fq target
     ,MIN(fiscal_quarter_start_date) as first_day_of_fiscal_year
    from prod.legacy.sheetload_static_targets_web_direct_fy26 targets
--     left join prod.COMMON.DIM_DATE
--     on targets.fiscal_quarter_start_date = dim_date.DATE_ACTUAL
    group by 1,2,3,4)

, prep_date AS (

    SELECT *
    FROM "PROD".common_prep.prep_date)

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
      segment,
      booked_target_fq/DAYS_IN_FISCAL_QUARTER_COUNT                                     AS daily_allocated_target -- daily allocated split across the quarter
      from targets_fq
      INNER JOIN prep_date
      ON targets_fq.fiscal_quarter_start_date = prep_date.FIRST_DAY_OF_FISCAL_QUARTER)

, targets_daily_year AS (

    SELECT
      prep_date.fiscal_year,
      prep_date.date_day                                                                AS target_date,
      prep_date.date_id                                                                 AS target_date_id,
      DATEADD('day', 1, target_date)                                                    AS report_target_date,
      geo,
      segment,
      booked_target_fy/365                                                              AS daily_allocated_target_year -- daily allocated target split across the year
      from targets_fy
      INNER JOIN prep_date
      ON targets_fy.first_day_of_fiscal_year = prep_date.FIRST_DAY_OF_FISCAL_YEAR)


   ----- annie

-- , targets_fq as (
--     select
--         time_period as target_month,
--         targets.fiscal_quarter_start_date,
--         geo,
--         UPPER(segment) AS segment,
--         SUM(target) as booked_target_fq,
--         MIN(fiscal_quarter_start_date) as first_day_of_fiscal_year
--     from prod.legacy.sheetload_static_targets_web_direct_fy26 targets
--     group by 1,2,3,4
--     )

, closed_won_wd_targets as (
  SELECT

    targets_daily_year.target_date AS date_actual,
    prep_date.first_day_of_week,
    prep_date.first_day_of_month as month_year,
    prep_date.fiscal_quarter_name_fy,
    targets_daily_year.FISCAL_YEAR,
    true as is_mid_market_plus,
    CASE
        WHEN geo = 'SMB' THEN TRUE ELSE FALSE END as smb_flag,
    'Web Direct Generated'    as sales_qualified_source_name,
    'Web Direct'              as web_direct_or_sales_assisted,
    geo                       as role_level_1,
    null                      as delivery_type,
    null                      as trials,
    null                      as valuable_trials,
    null                      as paying_signup_from_trial,
    null                      as activations_from_vs_trial,
    null                      as total_activations,
    null                      as valuable_activations,
    null                      as new_logo_deals,
    SUM(daily_allocated_target_year)         as new_logo_target,
    current_date - current_first_day_of_week as current_day_of_week,
    days_in_month

    from targets_daily_year
    INNER JOIN "PROD".common_prep.prep_date
      ON targets_daily_year.target_date = prep_date.DATE_ACTUAL
    join days_in_month
      on prep_date.first_day_of_month = days_in_month.first_day_of_month
    GROUP BY ALL
    ),

-- trial data
trials_with_conversion AS (

  SELECT
    ultimate_parent_namespace_id,
    first_trial_start_date,
    has_team_activation,
    case 
        when first_trial_start_date <= '2024-10-16' then DATEADD('day', 45, first_trial_start_date) 
        when first_trial_start_date > '2024-10-16' and first_trial_start_date < '2025-08-12' then DATEADD('day', 75, first_trial_start_date) 
        when first_trial_start_date > '2025-08-12' then DATEADD('day', 45, first_trial_start_date) 
     end AS expected_conversion_date,
     dateadd('day', 14, namespace_created_date) as mature_activation_date,
    DATEDIFF('day', first_trial_start_date, first_paid_subscription_start_date) AS days_since_trial_start_at_first_paid_conversion,
    IFF(days_since_trial_start_at_first_paid_conversion <= 75, TRUE, FALSE) AS did_convert_within_75_days,
    first_paid_subscription_is_first_order,
    creator_is_valuable_signup
  FROM common_mart_product.rpt_namespace_onboarding
  WHERE first_trial_start_date IS NOT NULL --namespace trialed
    AND first_trial_type IN (1, 5) --only Ultimate trials from free namespaces
    AND (days_since_trial_start_at_first_paid_conversion >= 0 --paid conversion on or after trial start date
      OR days_since_trial_start_at_first_paid_conversion IS NULL) --or did not convert
    AND first_trial_start_date >= DATEADD('month', -27, DATE_TRUNC('month', CURRENT_DATE)) --trial started in last 27 months (able to get YoY for 13 rolling months)
    AND namespace_type = 'Group' --only group namespaces
    AND (is_deleted = FALSE OR is_deleted IS NULL) --namespace not deleted

), activation AS (

  SELECT
    ultimate_parent_namespace_id,
    namespace_created_date,
    has_team_activation,
    dateadd('day', 14, namespace_created_date) as mature_activation_date,
    first_paid_subscription_is_first_order,
    creator_is_valuable_signup,
    first_trial_start_date,
    registration_type,
    first_trial_type
  FROM common_mart_product.rpt_namespace_onboarding  
  WHERE 1=1
    AND namespace_type in ('Group', 'User') --only group namespaces
    AND (is_deleted = FALSE OR is_deleted IS NULL) --namespace not deleted
    and namespace_created_date > '2024-02-01'
    and registration_type = 'free'
), 

free_to_paid as (
  SELECT
  expected_conversion_date     as date_actual,
  dim_date.first_day_of_week,
  dim_date.first_day_of_month  as month_year,
  dim_date.fiscal_quarter_name,
  dim_date.FISCAL_YEAR,

  null as is_mid_market_plus,
  null as smb_flag,
  null as sales_qualified_source_name,
  null as web_direct_or_sales_assisted,
  null as role_level_1,

  'SaaS'                      as delivery_type,
  COUNT(iff(expected_conversion_date < CURRENT_DATE, 
          ultimate_parent_namespace_id,
          null)) AS trials,
  COUNT(iff(expected_conversion_date < CURRENT_DATE 
          and creator_is_valuable_signup,
          ultimate_parent_namespace_id, 
          null)) AS valuable_trials,
  COUNT(IFF(expected_conversion_date < CURRENT_DATE 
          and did_convert_within_75_days = TRUE 
          and creator_is_valuable_signup, 
          ultimate_parent_namespace_id,
          NULL)) AS paying_signup_from_trial,
  null                      as activations_from_vs_trial,
  null                      as total_activations,
  null                      as valuable_activations,
  null                      as new_logo_deals,
  null                      as new_logo_target,
  current_date - current_first_day_of_week as current_day_of_week,
  days_in_month

  FROM trials_with_conversion
      join common.dim_date
          on dim_date.date_day = trials_with_conversion.expected_conversion_date
      join days_in_month
      on dim_date.first_day_of_month = days_in_month.first_day_of_month
  where 
  expected_conversion_date < CURRENT_DATE
  group by all 
),

activations_from_trial as (
  SELECT
  mature_activation_date       as date_actual,
  dim_date.first_day_of_week,
  dim_date.first_day_of_month  as month_year,
  dim_date.fiscal_quarter_name,
  dim_date.FISCAL_YEAR,

  null                      as is_mid_market_plus,
  null                      as smb_flag,
  null                      as sales_qualified_source_name,
  null                      as web_direct_or_sales_assisted,
  null                      as role_level_1,
  'SaaS'                    as delivery_type,
  null                      AS trials,
  null                      AS valuable_trials,
  null                      AS paying_signup_from_trial,
  count(ultimate_parent_namespace_id)  as activations_from_vs_trial,
  null                      as total_activations,
  null                      as valuable_activations,
  null                      as new_logo_deals,
  null                      as new_logo_target,
  current_date - current_first_day_of_week as current_day_of_week,
  days_in_month

  FROM activation
    join common.dim_date
        on dim_date.date_day = activation.mature_activation_date
    join days_in_month
      on dim_date.first_day_of_month = days_in_month.first_day_of_month
  where mature_activation_date < CURRENT_DATE
    and  first_trial_start_date IS NOT NULL --namespace trialed
    AND first_trial_type IN (1, 5) --only Ultimate trials from free namespaces
  group by all 
),

total_activations as (
  SELECT
  mature_activation_date as date_actual,
  dim_date.first_day_of_week,
  dim_date.first_day_of_month  as month_year,
  dim_date.fiscal_quarter_name,
  dim_date.FISCAL_YEAR,

  null as is_mid_market_plus,
  null as smb_flag,
  null as sales_qualified_source_name,
  null as web_direct_or_sales_assisted,
  null as role_level_1,
  'SaaS'                    as delivery_type,
  null                      AS trials,
  null                      AS valuable_trials,
  null                      AS paying_signup_from_trial,
  null                      as activations_from_vs_trial,
  count(ultimate_parent_namespace_id)                                        as total_activations,
  count(iff(creator_is_valuable_signup, ultimate_parent_namespace_id, null)) as valuable_activations,
  null                      as new_logo_deals,
  null                      as new_logo_target,
  current_date - current_first_day_of_week as current_day_of_week,
  days_in_month

  FROM activation
    join common.dim_date
        on dim_date.date_day = activation.mature_activation_date
    join days_in_month
      on dim_date.first_day_of_month = days_in_month.first_day_of_month
  where mature_activation_date < CURRENT_DATE
  group by all 
)




,ending_union as (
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

  union all

  select
  *
  from
  activations_from_trial

  union all

  select
  *
  from
  total_activations

  union all 

  select
  *
  from
  free_to_paid

)

SELECT 
    ending_union.date_actual,
    ending_union.first_day_of_week,
    ending_union.month_year as first_day_of_month,
    ending_union.fiscal_quarter_name,
    ending_union.fiscal_year,
    dim_date.FIRST_DAY_OF_FISCAL_year,
    dim_date.current_day_of_fiscal_quarter_normalised,
    dim_date.CURRENT_FISCAL_QUARTER_NAME_FY,
    dim_date.CURRENT_FIRST_DAY_OF_FISCAL_QUARTER,
    dim_date.CURRENT_FIRST_DAY_OF_MONTH,
    dim_date.current_day_of_month,
    dim_date.current_first_day_of_week,
    CASE
     WHEN DATEDIFF('day',dim_date.first_day_of_fiscal_quarter, dim_date.date_actual) <= 6 THEN dim_date.first_day_of_fiscal_quarter
     ELSE dim_date.first_day_of_week
     END AS first_day_of_week_modified,
    CASE
     WHEN DATEDIFF('day',dim_date.current_first_day_of_fiscal_quarter, dim_date.current_date_actual) <= 6 THEN dim_date.current_first_day_of_fiscal_quarter
     ELSE dim_date.current_first_day_of_week
     END AS current_first_day_of_week_modified,
    dim_date.DAYS_IN_FISCAL_QUARTER_COUNT,
    dim_date.DAYS_IN_MONTH_COUNT,
    current_date - current_first_day_of_week as current_day_of_week,
    --data
    ending_union.is_mid_market_plus,
    ending_union.smb_flag,
    ending_union.sales_qualified_source_name,
    ending_union.web_direct_or_sales_assisted,
    ending_union.role_level_1,
    ending_union.delivery_type,
    ending_union.trials,
    ending_union.valuable_trials,
    ending_union.paying_signup_from_trial,
    ending_union.activations_from_vs_trial,
    ending_union.new_logo_deals,
    ending_union.new_logo_target
FROM ending_union
LEFT JOIN prod.common.DIM_DATE
    ON ending_union.DATE_ACTUAL = DIM_DATE.DATE_ACTUAL
WHERE MONTH_YEAR < ' 2026-03-01'
