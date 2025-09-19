/*
Trial and opportunity data report combining trial signups, opportunity targets, 
and closed won deals for marketing and sales analysis
*/

{{ simple_cte([
    ('mart_crm_opportunity', 'mart_crm_opportunity'),
    ('person', 'mart_crm_person'),
    ('member', 'sfdc_campaign_member'),
    ('onboarding', 'rpt_namespace_onboarding'),
    ('dim_date', 'dim_date'),
    ('user', 'dim_crm_user_hierarchy')
]) }},

-- {{ simple_cte([
--     ('mart_crm_opportunity', 'mart_crm_opportunity'),
--     ('person', 'mart_crm_person'),
--     ('member', 'sfdc_campaign_member'),
--     ('onboarding', 'rpt_namespace_onboarding'),
--     ('dim_date', 'dim_date'),
--     -- ('targets', 'fct_sales_funnel_target_pivoted'),
--     ('user', 'dim_crm_user_hierarchy')
--     -- ('scaffold', 'rpt_gtm_scaffold'),
--     -- ('prep_date', 'prep_date'),
--     -- ('rpt_wd_targets_daily', 'rpt_wd_targets_daily')
-- ]) }},

opportunity_mapper AS (

  SELECT
    mart_crm_opportunity.dim_crm_account_id,
    person.sfdc_record_id,
    subscription_start_date,
    is_mid_market_plus,
    IFF(REPORT_ROLE_LEVEL_1 = 'SMB', TRUE, FALSE)                          AS smb_flag,
    sales_qualified_source_name,
    IFF(SALES_QUALIFIED_SOURCE_NAME = 'Web Direct Generated', TRUE, FALSE) AS web_direct_or_sales_assisted,
    REPORT_ROLE_LEVEL_1,
    mart_crm_opportunity.is_new_logo_first_order,
    mart_crm_opportunity.new_logo_count
  FROM mart_crm_opportunity
  --PROD.restricted_safe_common_mart_sales.mart_crm_opportunity AS opportunity
  LEFT JOIN person
  --PROD.common_mart_marketing.mart_crm_person AS person
    ON person.dim_crm_account_id = mart_crm_opportunity.dim_crm_account_id

),

sm_trials_prep AS (

  SELECT
    member.campaign_member_created_date,
    person.dim_crm_account_id,
    person.sfdc_record_id
  FROM member
  -- PROD.legacy.sfdc_campaign_member AS member
  LEFT JOIN person
  -- PROD.common_mart_marketing.mart_crm_person AS person
    ON person.sfdc_record_id::VARCHAR = member.lead_or_contact_id::VARCHAR
  WHERE member.campaign_id = '70161000000VwZbAAK'
  GROUP BY 1, 2, 3

),

dotcom_prep AS (

  SELECT
    onboarding.ultimate_parent_namespace_id::VARCHAR                                     AS identifier_to_aggregate,
    COALESCE(onboarding.first_trial_start_date, onboarding.namespace_created_date)      AS date_day,
    NULL                                                                                AS is_mid_market_plus,
    NULL                                                                                AS smb_flag,
    NULL                                                                                AS sales_qualified_source_name,
    NULL                                                                                AS web_direct_or_sales_assisted,
    NULL                                                                                AS REPORT_ROLE_LEVEL_1,
    NULL                                                                                AS new_logo_count,
    onboarding.namespace_contains_valuable_signup,
    onboarding.has_team_activation,
    CASE 
      WHEN onboarding.first_trial_start_date IS NOT NULL THEN 'Trial' 
      ELSE 'Free' 
    END                                                                                 AS source_type,
    '.com'                                                                              AS delivery_type
  FROM onboarding
  -- PROD.common_mart_product.rpt_namespace_onboarding AS onboarding

),

sm_trials AS (

  SELECT
    trials.dim_crm_account_id::VARCHAR                                                  AS identifier_to_aggregate,
    campaign_member_created_date                                                        AS date_day,
    opportunity_mapper.is_mid_market_plus,
    opportunity_mapper.smb_flag,
    opportunity_mapper.sales_qualified_source_name,
    opportunity_mapper.web_direct_or_sales_assisted,
    opportunity_mapper.REPORT_ROLE_LEVEL_1,
    opportunity_mapper.new_logo_count,
    NULL                                                                                AS namespace_contains_valuable_signup,
    NULL                                                                                AS has_team_activation,
    'Trial'                                                                             AS source_type,
    'Self-Managed'                                                                      AS delivery_type
  FROM sm_trials_prep AS trials
  LEFT JOIN opportunity_mapper
    ON opportunity_mapper.sfdc_record_id = trials.sfdc_record_id

),

prep_unify AS (

  SELECT *
  FROM sm_trials

  UNION ALL

  SELECT *
  FROM dotcom_prep

),

dedup AS (

  SELECT
    prep_unify.identifier_to_aggregate,
    prep_unify.date_day,
    MAX(prep_unify.is_mid_market_plus)                                                  AS is_mid_market_plus,
    MAX(prep_unify.smb_flag)                                                            AS smb_flag,
    prep_unify.SALES_QUALIFIED_SOURCE_NAME,
    MAX(prep_unify.WEB_DIRECT_OR_SALES_ASSISTED)                                        AS web_direct_or_sales_assisted,
    prep_unify.report_role_level_1,
    MAX(prep_unify.new_logo_count)                                                      AS new_logo_count,
    MAX(prep_unify.namespace_contains_valuable_signup)                                  AS namespace_contains_valuable_signup,
    MAX(prep_unify.has_team_activation)                                                 AS has_team_activation,
    MAX(CASE WHEN SOURCE_TYPE = 'Trial' THEN 1 ELSE 0 END)                             AS Trialed,
    prep_unify.delivery_type
  FROM prep_unify
  GROUP BY ALL
  QUALIFY ROW_NUMBER() OVER (PARTITION BY IDENTIFIER_TO_AGGREGATE ORDER BY date_day DESC) = 1

),

trial_data AS (

  SELECT
    dim_date.date_day                                                                   AS date_actual,
    dim_date.last_day_of_month                                                          AS month_year,
    dim_date.fiscal_quarter_name_fy,
    dim_date.fiscal_year,
    dim_date.last_day_of_month                                                          AS signup_month,
    dim_date.fiscal_quarter_name_fy                                                     AS signup_fiscal_quarter,
    fq_mature.last_day_of_month                                                         AS trial_mature_month,
    fq_mature.fiscal_quarter_name_fy                                                    AS trial_mature_fiscal_quarter,
    NULL                                                                                AS is_mid_market_plus,
    NULL                                                                                AS smb_flag,
    NULL                                                                                AS sales_qualified_source_name,
    NULL                                                                                AS web_direct_or_sales_assisted,
    NULL                                                                                AS role_level_1,
    delivery_type,
    COUNT(DISTINCT IFF(Trialed = 1, dedup.identifier_to_aggregate, NULL))              AS trials,
    NULL                                                                                AS trial_goal,
    COUNT(DISTINCT 
      IFF(Trialed = 1 AND dedup.namespace_contains_valuable_signup = TRUE, 
          identifier_to_aggregate, NULL))                                               AS valuable_trials,
    NULL                                                                                AS valuable_trials_goal,
    NULL                                                                                AS paying_signup_from_trial,
    COUNT(DISTINCT IFF(has_team_activation = TRUE, dedup.identifier_to_aggregate, NULL)) AS activations,
    NULL                                                                                AS activations_goal,
    COUNT(DISTINCT IFF(Trialed = 0, dedup.identifier_to_aggregate, NULL))              AS free_signups,
    NULL                                                                                AS new_logo_deals--,
    -- NULL                                                                                AS new_logo_target,
    -- NULL                                                                                AS new_logo_target_qtd,
    -- NULL                                                                                AS new_logo_target_ytd
  FROM dedup
  INNER JOIN dim_date
  --PROD.common.dim_date AS dim_date
    ON dim_date.date_day = dedup.date_day
  INNER JOIN dim_date AS fq_mature
  -- PROD.common.dim_date AS fq_mature
    ON fq_mature.date_day = DATEADD(DAY, 45, dedup.date_day)
  GROUP BY ALL

),

/*
Opportunity and target data section
*/

-- targets AS (

--   SELECT
--     dim_order_type_id,
--     dim_sales_qualified_source_id,
--     targets.dim_crm_user_hierarchy_sk,
--     target_date_id,
--     SUM(new_logos_daily_allocated_target)                                               AS new_logos_daily_allocated_target,
--     SUM(new_logos_quarterly_allocated_target)                                           AS new_logos_quarterly_allocated_target,
--     SUM(new_logos_yearly_allocated_target)                                              AS new_logos_yearly_allocated_target,
--     SUM(new_logos_quarter_to_date_allocated_target)                                     AS new_logos_quarter_to_date_allocated_target,
--     SUM(new_logos_year_to_date_allocated_target)                                        AS new_logos_year_to_date_allocated_target
--   FROM targets
--   --PROD.restricted_safe_common.fct_sales_funnel_target_pivoted AS targets
--   LEFT JOIN user
--   --PROD.common.dim_crm_user_hierarchy AS user
--     ON targets.dim_crm_user_hierarchy_sk = user.dim_crm_user_hierarchy_sk
--   WHERE dim_order_type_id = 'afc8fe87cec7435c0e7d6098d6ed1bb1' -- = 1. New - First Order
--   GROUP BY 1, 2, 3, 4

-- ),

-- fo_targets_scaffold AS (

--   SELECT
--     scaffold.date_actual,
--     scaffold.day_of_fiscal_quarter,
--     scaffold.day_of_fiscal_year,
--     scaffold.fiscal_quarter_name_fy,
--     scaffold.fiscal_year,
--     scaffold.first_day_of_month,
--     scaffold.crm_user_role_level_1,
--     scaffold.crm_user_role_level_2,
--     scaffold.sales_qualified_source_name,
--     scaffold.order_type_name,
--     targets.new_logos_daily_allocated_target,
--     targets.new_logos_quarterly_allocated_target,
--     targets.new_logos_yearly_allocated_target,
--     targets.new_logos_quarter_to_date_allocated_target,
--     targets.new_logos_year_to_date_allocated_target
--   FROM scaffold
--   -- PROD.restricted_safe_common_mart_sales.rpt_gtm_scaffold AS scaffold
--   LEFT JOIN targets
--     ON scaffold.date_id = targets.target_date_id
--       AND scaffold.dim_order_type_id = targets.dim_order_type_id
--       AND scaffold.dim_sales_qualified_source_id = targets.dim_sales_qualified_source_id
--       AND scaffold.dim_crm_current_account_set_hierarchy_sk = targets.dim_crm_user_hierarchy_sk
--   LEFT JOIN dim_date
--   -- PROD.common.dim_date AS dim_date
--     ON dim_date.date_actual = scaffold.date_actual

-- ),

-- /*
-- Begin union CTEs for combining different data sources
-- */

-- closed_won_targets AS (

--   SELECT
--     fo_targets_scaffold.date_actual,
--     fo_targets_scaffold.first_day_of_month                                              AS month_year,
--     fo_targets_scaffold.fiscal_quarter_name_fy                                          AS fiscal_quarter_name,
--     fo_targets_scaffold.fiscal_year,
--     NULL                                                                                AS signup_month,
--     NULL                                                                                AS signup_fiscal_quarter,
--     NULL                                                                                AS trial_mature_month,
--     NULL                                                                                AS trial_mature_fiscal_quarter,
--     CASE
--       WHEN fo_targets_scaffold.fiscal_year <= 2025 
--         AND crm_user_role_level_1 IN ('AMER', 'EMEA', 'APJ')
--         THEN TRUE
--       WHEN fo_targets_scaffold.fiscal_year >= 2026 
--         AND (crm_user_role_level_1 IN ('AMER', 'EMEA', 'APJ') 
--              OR crm_user_role_level_2 = 'SMB_BASE')
--         THEN TRUE
--       ELSE FALSE
--     END                                                                                 AS is_mid_market_plus,
--     CASE WHEN crm_user_role_level_1 = 'SMB' THEN TRUE ELSE FALSE END                   AS smb_flag,
--     sales_qualified_source_name,
--     CASE
--       WHEN SALES_QUALIFIED_SOURCE_NAME = 'Web Direct Generated' THEN 'Web Direct'
--       ELSE 'Sales Assisted'
--     END                                                                                 AS web_direct_or_sales_assisted,
--     crm_user_role_level_1                                                               AS role_level_1,
--     NULL                                                                                AS delivery_type,
--     NULL                                                                                AS trials,
--     NULL                                                                                AS trial_goal,
--     NULL                                                                                AS valuable_trials,
--     NULL                                                                                AS valuable_trials_goal,
--     NULL                                                                                AS paying_signup_from_trial,
--     NULL                                                                                AS activations,
--     NULL                                                                                AS activations_goal,
--     NULL                                                                                AS free_signups,
--     NULL                                                                                AS new_logo_deals,
--     SUM(new_logos_daily_allocated_target)                                               AS new_logo_target,
--     SUM(new_logos_quarter_to_date_allocated_target)                                     AS new_logo_target_qtd,
--     SUM(new_logos_year_to_date_allocated_target)                                        AS new_logo_target_ytd
--   FROM fo_targets_scaffold
--   INNER JOIN dim_date 
--   --PROD.common.dim_date AS dim_date
--     ON dim_date.date_actual = fo_targets_scaffold.date_actual
--   WHERE fo_targets_scaffold.DATE_ACTUAL > '2025-02-01'
--   GROUP BY ALL

-- ),

closed_won_opps AS (

  SELECT
    date_actual,
    close_month                                                                         AS month_year,
    close_fiscal_quarter_name                                                           AS fiscal_quarter_name,
    close_fiscal_year                                                                   AS fiscal_year,
    NULL                                                                                AS signup_month,
    NULL                                                                                AS signup_fiscal_quarter,
    NULL                                                                                AS trial_mature_month,
    NULL                                                                                AS trial_mature_fiscal_quarter,
    is_mid_market_plus,
    CASE WHEN REPORT_ROLE_LEVEL_1 = 'SMB' THEN TRUE ELSE FALSE END                     AS smb_flag,
    sales_qualified_source_name,
    CASE
      WHEN SALES_QUALIFIED_SOURCE_NAME = 'Web Direct Generated' THEN 'Web Direct'
      ELSE 'Sales Assisted'
    END                                                                                 AS web_direct_or_sales_assisted,
    report_role_level_1                                                                 AS role_level_1,
    NULL                                                                                AS delivery_type,
    NULL                                                                                AS trials,
    NULL                                                                                AS trial_goal,
    NULL                                                                                AS valuable_trials,
    NULL                                                                                AS valuable_trials_goal,
    NULL                                                                                AS paying_signup_from_trial,
    NULL                                                                                AS activations,
    NULL                                                                                AS activations_goal,
    NULL                                                                                AS free_signups,
    SUM(new_logo_count)                                                                 AS new_logo_deals--,
    -- NULL                                                                                AS new_logo_target,
    -- NULL                                                                                AS new_logo_target_qtd,
    -- NULL                                                                                AS new_logo_target_ytd
  FROM mart_crm_opportunity
  -- PROD.restricted_safe_common_mart_sales.mart_crm_opportunity AS mart_crm_opportunity
  JOIN dim_date
  -- PROD.common.dim_date AS dim_date
    ON dim_date.date_actual = mart_crm_opportunity.close_date
  WHERE 1 = 1
    AND is_booked_net_arr
    AND close_date >= '2024-02-01'
  GROUP BY 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20

),

-- /*
-- Web Direct target data section
-- */

-- prep_date AS (

--   SELECT *
--   FROM prep_date
--   -- PROD.common_prep.prep_date

-- ),

-- rpt_wd_targets_daily AS (

--   SELECT *
--   FROM rpt_wd_targets_daily
--   --PROD.restricted_safe_common_mart_sales.rpt_wd_targets_daily

-- ),

-- closed_won_wd_targets_prep AS (

--   SELECT
--     targets_daily_year.target_date,
--     prep_date.first_day_of_month                                                        AS month_year,
--     prep_date.fiscal_quarter_name_fy,
--     targets_daily_year.FISCAL_YEAR,
--     TRUE                                                                                AS is_mid_market_plus,
--     IFF(geo = 'SMB', TRUE, FALSE)                                                       AS smb_flag,
--     'Web Direct Generated'                                                              AS sales_qualified_source_name,
--     'Web Direct'                                                                        AS web_direct_or_sales_assisted,
--     geo                                                                                 AS role_level_1,
--     SUM(daily_allocated_target)                                                         AS new_logo_target,
--     SUM(qtd_new_logo_target)                                                            AS qtd_new_logo_target,
--     SUM(ytd_new_logo_target)                                                            AS ytd_new_logo_target
--   FROM rpt_wd_targets_daily AS targets_daily_year
--   INNER JOIN prep_date
--   -- PROD.common_prep.prep_date AS prep_date
--     ON targets_daily_year.target_date = prep_date.DATE_ACTUAL
--   GROUP BY 1, 2, 3, 4, 5, 6, 7, 8, 9

-- ),

-- closed_won_wd_targets AS (

--   SELECT
--     targets_daily_year.target_date                                                      AS date_actual,
--     month_year,
--     fiscal_quarter_name_fy,
--     targets_daily_year.FISCAL_YEAR,
--     NULL                                                                                AS signup_month,
--     NULL                                                                                AS signup_fiscal_quarter,
--     NULL                                                                                AS trial_mature_month,
--     NULL                                                                                AS trial_mature_fiscal_quarter,
--     is_mid_market_plus,
--     smb_flag,
--     sales_qualified_source_name,
--     web_direct_or_sales_assisted,
--     role_level_1,
--     NULL                                                                                AS delivery_type,
--     NULL                                                                                AS trials,
--     NULL                                                                                AS trial_goal,
--     NULL                                                                                AS valuable_trials,
--     NULL                                                                                AS valuable_trials_goal,
--     NULL                                                                                AS paying_signup_from_trial,
--     NULL                                                                                AS activations,
--     NULL                                                                                AS activations_goal,
--     NULL                                                                                AS free_signups,
--     NULL                                                                                AS new_logo_deals,
--     new_logo_target,
--     SUM(COALESCE(new_logo_target, 0)) OVER (
--       PARTITION BY fiscal_quarter_name_fy,
--                    role_level_1,
--                    sales_qualified_source_name
--       ORDER BY target_date
--       ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)                                 AS qtd_new_logo_target,
--     SUM(COALESCE(targets_daily_year.new_logo_target, 0)) OVER (
--       PARTITION BY targets_daily_year.FISCAL_YEAR,
--                    role_level_1,
--                    sales_qualified_source_name
--       ORDER BY target_date
--       ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)                                 AS ytd_new_logo_target
--   FROM closed_won_wd_targets_prep AS targets_daily_year

-- ),

ending_union AS (

  SELECT *
  FROM closed_won_opps

  -- UNION ALL

  -- SELECT *
  -- FROM closed_won_targets

  -- UNION ALL

  -- SELECT *
  -- FROM closed_won_wd_targets

  UNION ALL

  SELECT *
  FROM trial_data 

),

final AS (

  SELECT
    ending_union.date_actual,
    ending_union.month_year,
    ending_union.fiscal_quarter_name,
    ending_union.fiscal_year,
    dim_date.first_day_of_fiscal_year,
    dim_date.first_day_of_fiscal_quarter,
    ending_union.month_year as first_day_of_month,
    IFF(DATEDIFF('day', dim_date.first_day_of_fiscal_quarter, dim_date.date_actual) <= 6,
        dim_date.first_day_of_fiscal_quarter,
        dim_date.first_day_of_week)                                                     AS first_day_of_week_modified,
    dim_date.current_fiscal_quarter_name_fy,
    dim_date.current_fiscal_year,
    dim_date.current_first_day_of_fiscal_quarter,
    dim_date.current_first_day_of_month,
    dim_date.current_first_day_of_fiscal_year,
    IFF(DATEDIFF('day', dim_date.current_first_day_of_fiscal_quarter, dim_date.current_date_actual) <= 6,
        dim_date.current_first_day_of_fiscal_quarter,
        dim_date.current_first_day_of_week)                                             AS current_first_day_of_week_modified,
    dim_date.current_day_of_fiscal_year,
    dim_date.current_day_of_fiscal_quarter_normalised,
    dim_date.current_day_of_month,
    current_date - current_first_day_of_week_modified                                    AS current_day_of_week,
    dim_date.DAY_OF_MONTH,
    dim_date.DAY_OF_FISCAL_QUARTER_NORMALISED,
    dim_date.DAY_OF_FISCAL_YEAR,
    ending_union.DATE_ACTUAL - first_day_of_week_modified                                AS day_of_week,
    dim_date.DAYS_IN_FISCAL_QUARTER_COUNT,
    dim_date.DAYS_IN_MONTH_COUNT,
    ending_union.signup_month,
    ending_union.signup_fiscal_quarter,
    ending_union.trial_mature_month,
    -- Data columns
    ending_union.trial_mature_fiscal_quarter,
    ending_union.is_mid_market_plus,
    ending_union.smb_flag,
    ending_union.sales_qualified_source_name,
    ending_union.web_direct_or_sales_assisted,
    ending_union.role_level_1,
    CASE 
      WHEN ending_union.is_mid_market_plus = FALSE
        AND ending_union.role_level_1 = 'SMB' THEN TRUE
        ELSE FALSE END                                                                    AS base_flag,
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
    -- ending_union.new_logo_target,
    -- ending_union.new_logo_target_qtd,
    -- ending_union.new_logo_target_ytd
  FROM ending_union
  LEFT JOIN dim_date
    ON ending_union.DATE_ACTUAL = DIM_DATE.DATE_ACTUAL
  WHERE MONTH_YEAR < '2026-03-01'
  ORDER BY DATE_ACTUAL

)

SELECT *
FROM final