
WITH opportunity_mapper AS (

    SELECT
        opportunity.dim_crm_account_id,
        person.sfdc_record_id,
        subscription_start_date,
        is_mid_market_plus,
        IFF(REPORT_ROLE_LEVEL_1 = 'SMB', TRUE, FALSE)                          AS smb_flag,
        sales_qualified_source_name,
        IFF(SALES_QUALIFIED_SOURCE_NAME = 'Web Direct Generated', TRUE, FALSE) as web_direct_or_sales_assisted,
        REPORT_ROLE_LEVEL_1,
        opportunity.is_new_logo_first_order,
        opportunity.new_logo_count
    FROM PROD.restricted_safe_common_mart_sales.mart_crm_opportunity opportunity
    LEFT JOIN PROD.common_mart_marketing.mart_crm_person person
        ON person.dim_crm_account_id = opportunity.dim_crm_account_id)

, sm_trials_prep AS (

    SELECT
        member.campaign_member_created_date,
        person.dim_crm_account_id,
        person.sfdc_record_id
    FROM
    PROD.legacy.sfdc_campaign_member member
    LEFT JOIN
    PROD.common_mart_marketing.mart_crm_person person
            ON person.sfdc_record_id::VARCHAR = member.lead_or_contact_id::VARCHAR
    WHERE member.campaign_id = '70161000000VwZbAAK'
    GROUP BY 1,2,3
)

, dotcom_prep AS (

    SELECT
    onboarding.ultimate_parent_namespace_id::VARCHAR AS identifier_to_aggregate,
    COALESCE(onboarding.first_trial_start_date,onboarding.namespace_created_date) AS date_day,
    NULL AS is_mid_market_plus,
    NULL AS smb_flag,
    NULL AS sales_qualified_source_name,
    NULL AS web_direct_or_sales_assisted,
    NULL AS REPORT_ROLE_LEVEL_1,
    NULL AS new_logo_count,
    onboarding.namespace_contains_valuable_signup,
    onboarding.has_team_activation,
    CASE WHEN onboarding.first_trial_start_date IS NOT NULL THEN 'Trial' ELSE 'Free' END AS source_type,
    '.com' AS delivery_type
    FROM
    PROD.common_mart_product.rpt_namespace_onboarding onboarding )
    --LEFT JOIN opportunity_mapper m ON m.sfdc_record_id::VARCHAR = o.sfdc_record_id::VARCHAR

, sm_trials AS (

    SELECT
        trials.dim_crm_account_id::VARCHAR AS identifier_to_aggregate,
        campaign_member_created_date AS date_day,
        mapper.is_mid_market_plus,
        mapper.smb_flag,
        mapper.sales_qualified_source_name,
        mapper.web_direct_or_sales_assisted,
        mapper.REPORT_ROLE_LEVEL_1,
        mapper.new_logo_count,
        NULL AS namespace_contains_valuable_signup,
        NULL AS has_team_activation,
        'Trial' AS source_type,
        'Self-Managed' AS delivery_type
    FROM sm_trials_prep AS trials
    LEFT JOIN opportunity_mapper mapper
        ON mapper.sfdc_record_id = trials.sfdc_record_id
)

, prep_unify AS (
    SELECT *
    FROM sm_trials

    UNION ALL

    SELECT *
    FROM dotcom_prep
)

, dedup AS (

    SELECT
        prep_unify.identifier_to_aggregate,
        prep_unify.date_day,
        MAX(prep_unify.is_mid_market_plus) AS is_mid_market_plus,
        MAX(prep_unify.smb_flag) AS smb_flag,
        prep_unify.SALES_QUALIFIED_SOURCE_NAME,
        MAX(prep_unify.WEB_DIRECT_OR_SALES_ASSISTED) AS web_direct_or_sales_assisted,
        prep_unify.report_role_level_1,
        MAX(prep_unify.new_logo_count) AS new_logo_count,
        MAX(prep_unify.namespace_contains_valuable_signup) AS namepsace_contains_valuable_signup,
        MAX(prep_unify.has_team_activation) AS has_team_activation,
        MAX(CASE WHEN SOURCE_TYPE = 'Trial' THEN 1 ELSE 0 END) AS Trialed,
        prep_unify.delivery_type
    FROM prep_unify
    GROUP BY ALL
    QUALIFY ROW_NUMBER() OVER (PARTITION BY IDENTIFIER_TO_AGGREGATE ORDER BY date_day DESC) = 1
)

, trial_data AS (
    SELECT
        dim_date.date_day                                                                                                                    AS date_actual,
        dim_date.first_day_of_week,
        dim_date.last_day_of_month                                                                                                           AS month_year,
        dim_date.fiscal_quarter_name_fy,
        dim_date.fiscal_year,
        dim_date.last_day_of_month                                                                                                           AS signup_month,
        dim_date.fiscal_quarter_name_fy                                                                                                      AS signup_fiscal_quarter,
        fq_mature.last_day_of_month                                                                                                          AS trial_mature_month,
        fq_mature.fiscal_quarter_name_fy                                                                           AS trial_mature_fiscal_quarter,
        NULL                                                                                                       AS is_mid_market_plus,
        NULL                                                                                                       AS smb_flag,
        NULL                                                                                                       AS sales_qualified_source_name,
        NULL                                                                                                       AS web_direct_or_sales_assisted,
        NULL                                                                                                       AS role_level_1,
        delivery_type,
        COUNT(DISTINCT IFF(Trialed = 1, dedup.identifier_to_aggregate, NULL))                                      AS trials,
        NULL                                                                                                       AS trial_goal,
        COUNT(DISTINCT
              IFF(Trialed = 1 AND dedup.namepsace_contains_valuable_signup = TRUE, identifier_to_aggregate, NULL)) AS valuable_trials,
        NULL                                                                                                       AS valuable_trials_goal,
        NULL                                                                                                       AS paying_signup_from_trial,
        COUNT(DISTINCT IFF(has_team_activation = TRUE, dedup.identifier_to_aggregate, NULL))                       AS activations,
        NULL                                                                                                       AS activations_goal,
        COUNT(DISTINCT IFF(Trialed = 0, dedup.identifier_to_aggregate, NULL))                                      AS free_signups,
        NULL                                                                                                       AS new_logo_deals,
        NULL                                                                                                       AS new_logo_target,
        NULL                                                                                                       AS new_logo_target_qtd,
        NULL                                                                                                       AS new_logo_target_ytd
    FROM dedup
    INNER JOIN PROD.common.dim_date
            ON dim_date.date_day = dedup.date_day
    INNER JOIN PROD.common.dim_date AS fq_mature
            ON fq_mature.date_day = DATEADD(DAY,45,dedup.date_day)
    GROUP BY ALL
)

, targets AS (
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


, prep_date AS (

    SELECT *
    FROM "PROD".common_prep.prep_date)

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
    UNION ALL 
    SELECT
    *
    FROM data 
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

-- -- -----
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

-- begin union ctes
, closed_won_targets as (

    SELECT
        fo_targets_scaffold.date_actual,
        fo_targets_scaffold.first_day_of_month        as month_year,
        fo_targets_scaffold.fiscal_quarter_name_fy    as fiscal_quarter_name,
        fo_targets_scaffold.fiscal_year,
        null                      as signup_month,
        null                      as signup_fiscal_quarter,
        null                                            as trial_mature_month,
        null                                            as trial_mature_fiscal_quarter,
        case
          when fo_targets_scaffold.fiscal_year <= 2025 and crm_user_role_level_1 IN ('AMER', 'EMEA', 'APJ')
            then true
          when fo_targets_scaffold.fiscal_year >= 2026 and
            (crm_user_role_level_1 IN ('AMER', 'EMEA', 'APJ') or crm_user_role_level_2 = 'SMB_BASE')
            then true
          else false
          end                                                                                        is_mid_market_plus,
        IFF(crm_user_role_level_1 = 'SMB', TRUE, FALSE)                                           as smb_flag,
        sales_qualified_source_name,
        IFF(SALES_QUALIFIED_SOURCE_NAME = 'Web Direct Generated', 'Web Direct', 'Sales Assisted') as web_direct_or_sales_assisted,
        crm_user_role_level_1                                                                     as role_level_1,
        null                                                                                      as delivery_type,
        null                                                                                      as trials,
        null                                                                                      as trial_goal,
        null                                                                                      as valuable_trials,
        null                                                                                      as valuable_trials_goal,
        null                                                                                      as paying_signup_from_trial,
        null                                                                                      as activations,
        null                                                                                      as activations_goal,
        null                                                                                      as free_signups,
        null                                                                                      as new_logo_deals,
        sum(new_logos_daily_allocated_target) as new_logo_target,
        SUM(new_logos_quarter_to_date_allocated_target) as new_logo_target_qtd,
        SUM(new_logos_year_to_date_allocated_target)    as new_logo_target_ytd
    FROM fo_targets_scaffold
    WHERE fo_targets_scaffold.DATE_ACTUAL >= '2025-02-01'
    GROUP BY ALL
    )
--
-- SELECT SUM(new_logo_target)
-- FROM closed_won_targets
--    WHERE FISCAL_YEAR = 2026;

, closed_won_opps as (

    SELECT
      dim_date.date_actual,
--       dim_date.first_day_of_week,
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
--     join days_in_month
--       on mart_crm_opportunity.close_month = days_in_month.first_day_of_month
  WHERE 1=1
      and is_booked_net_arr
      and close_date >= '2024-02-01'
  GROUP BY 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19
    )


, prep_date AS (

    SELECT *
    FROM "PROD".common_prep.prep_date)

, rpt_wd_targets_daily AS (

SELECT *
FROM prod.restricted_safe_common_mart_sales.rpt_wd_targets_daily  --all_wd_final --TODO: ADDING WD

)

, closed_won_wd_targets_prep as (
  SELECT

    targets_daily_year.target_date,
--     prep_date.first_day_of_week,
    prep_date.first_day_of_month        as month_year,
    prep_date.fiscal_quarter_name_fy,
    targets_daily_year.FISCAL_YEAR,
    true                                as is_mid_market_plus,
    IFF(report_geo_adjusted = 'BASE', TRUE, FALSE)       as smb_flag,
    'Web Direct Generated'              as sales_qualified_source_name,
    'Web Direct'                        as web_direct_or_sales_assisted,
    report_geo_adjusted                 as role_level_1,
    SUM(daily_allocated_target)         AS new_logo_target,
    SUM(qtd_new_logo_target)            AS qtd_new_logo_target,
    SUM(ytd_new_logo_target)            AS ytd_new_logo_target
    from rpt_wd_targets_daily as targets_daily_year
    INNER JOIN "PROD".common_prep.prep_date
      ON targets_daily_year.target_date = prep_date.DATE_ACTUAL
--     join days_in_month
--       on prep_date.first_day_of_month = days_in_month.first_day_of_month
    GROUP BY 1,2,3,4,5,6,7,8,9
    )

, closed_won_wd_targets as (
  SELECT

    targets_daily_year.target_date AS date_actual,
--     first_day_of_week,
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
    qtd_new_logo_target,
    ytd_new_logo_target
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

-- TODO: ADDING FINAL
, final AS (
SELECT
    ending_union.date_actual,
--     ending_union.first_day_of_week,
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
    dim_Date.current_first_day_of_fiscal_year,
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
ORDER BY DATE_ACTUAL )

SELECT
   *
FROM final
-- WHERE fiscal_year = 2026
GROUP BY 1