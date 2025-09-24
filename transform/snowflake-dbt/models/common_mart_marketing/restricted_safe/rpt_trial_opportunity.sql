/*
Trial and opportunity data report combining trial signups, opportunity targets,
and closed won deals for marketing and sales analysis
*/

{{ simple_cte([
    ('opportunity', 'mart_crm_opportunity'),
    ('person', 'mart_crm_person'),
    ('member', 'sfdc_campaign_member'),
    ('onboarding', 'rpt_namespace_onboarding'),
    ('dim_date', 'dim_date')
]) }},

opportunity_mapper AS (

  SELECT
    mart_crm_opportunity.dim_crm_account_id,
    person.sfdc_record_id,
    subscription_start_date,
    is_mid_market_plus,
    IFF(report_role_level_1 = 'SMB', TRUE, FALSE)                          AS smb_flag,
    sales_qualified_source_name,
    IFF(sales_qualified_source_name = 'Web Direct Generated', TRUE, FALSE) AS web_direct_or_sales_assisted,
    report_role_level_1,
    mart_crm_opportunity.is_new_logo_first_order,
    mart_crm_opportunity.new_logo_count
  FROM opportunity AS mart_crm_opportunity
  LEFT JOIN person
    ON mart_crm_opportunity.dim_crm_account_id = person.dim_crm_account_id

),

sm_trials_prep AS (

  SELECT
    member.campaign_member_created_date,
    person.dim_crm_account_id,
    person.sfdc_record_id
  FROM member
  LEFT JOIN person
    ON person.sfdc_record_id::VARCHAR = member.lead_or_contact_id::VARCHAR
  WHERE member.campaign_id = '70161000000VwZbAAK'
  GROUP BY 1, 2, 3

),

dotcom_prep AS (

  SELECT
    onboarding.ultimate_parent_namespace_id::VARCHAR                               AS identifier_to_aggregate,
    COALESCE(onboarding.first_trial_start_date, onboarding.namespace_created_date) AS date_day,
    NULL                                                                           AS is_mid_market_plus,
    NULL                                                                           AS smb_flag,
    NULL                                                                           AS sales_qualified_source_name,
    NULL                                                                           AS web_direct_or_sales_assisted,
    NULL                                                                           AS report_role_level_1,
    NULL                                                                           AS new_logo_count,
    onboarding.namespace_contains_valuable_signup,
    onboarding.has_team_activation,
    CASE
      WHEN onboarding.first_trial_start_date IS NOT NULL THEN 'Trial'
      ELSE 'Free'
    END                                                                            AS source_type,
    '.com'                                                                         AS delivery_type
  FROM onboarding
  -- PROD.common_mart_product.rpt_namespace_onboarding AS onboarding

),

sm_trials AS (

  SELECT
    trials.dim_crm_account_id::VARCHAR AS identifier_to_aggregate,
    campaign_member_created_date       AS date_day,
    opportunity_mapper.is_mid_market_plus,
    opportunity_mapper.smb_flag,
    opportunity_mapper.sales_qualified_source_name,
    opportunity_mapper.web_direct_or_sales_assisted,
    opportunity_mapper.report_role_level_1,
    opportunity_mapper.new_logo_count,
    NULL                               AS namespace_contains_valuable_signup,
    NULL                               AS has_team_activation,
    'Trial'                            AS source_type,
    'Self-Managed'                     AS delivery_type
  FROM sm_trials_prep AS trials
  LEFT JOIN opportunity_mapper
    ON trials.sfdc_record_id = opportunity_mapper.sfdc_record_id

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
    MAX(prep_unify.is_mid_market_plus)                                AS is_mid_market_plus,
    MAX(prep_unify.smb_flag)                                          AS smb_flag,
    prep_unify.sales_qualified_source_name,
    MAX(prep_unify.web_direct_or_sales_assisted)                      AS web_direct_or_sales_assisted,
    prep_unify.report_role_level_1,
    MAX(prep_unify.new_logo_count)                                    AS new_logo_count,
    MAX(prep_unify.namespace_contains_valuable_signup)                AS namespace_contains_valuable_signup,
    MAX(prep_unify.has_team_activation)                               AS has_team_activation,
    MAX(CASE WHEN prep_unify.source_type = 'Trial' THEN 1 ELSE 0 END) AS trialed,
    prep_unify.delivery_type
  FROM prep_unify
  GROUP BY ALL
  QUALIFY ROW_NUMBER() OVER (PARTITION BY prep_unify.identifier_to_aggregate ORDER BY prep_unify.date_day DESC) = 1

),

trial_data AS (

  SELECT
    dim_date.date_day                                                                    AS date_actual,
    dim_date.last_day_of_month                                                           AS month_year,
    dim_date.fiscal_quarter_name_fy,
    dim_date.fiscal_year,
    dim_date.last_day_of_month                                                           AS signup_month,
    dim_date.fiscal_quarter_name_fy                                                      AS signup_fiscal_quarter,
    fq_mature.last_day_of_month                                                          AS trial_mature_month,
    fq_mature.fiscal_quarter_name_fy                                                     AS trial_mature_fiscal_quarter,
    NULL                                                                                 AS is_mid_market_plus,
    NULL                                                                                 AS smb_flag,
    NULL                                                                                 AS sales_qualified_source_name,
    NULL                                                                                 AS web_direct_or_sales_assisted,
    NULL                                                                                 AS role_level_1,
    delivery_type,
    COUNT(DISTINCT IFF(trialed = 1, dedup.identifier_to_aggregate, NULL))                AS trials,
    NULL                                                                                 AS trial_goal,
    COUNT(
      DISTINCT
      IFF(
        trialed = 1 AND dedup.namespace_contains_valuable_signup = TRUE,
        identifier_to_aggregate, NULL
      )
    )                                                                                    AS valuable_trials,
    NULL                                                                                 AS valuable_trials_goal,
    NULL                                                                                 AS paying_signup_from_trial,
    COUNT(DISTINCT IFF(has_team_activation = TRUE, dedup.identifier_to_aggregate, NULL)) AS activations,
    NULL                                                                                 AS activations_goal,
    COUNT(DISTINCT IFF(trialed = 0, dedup.identifier_to_aggregate, NULL))                AS free_signups,
    NULL                                                                                 AS new_logo_deals
  FROM dedup
  INNER JOIN dim_date

    ON dedup.date_day = dim_date.date_day
  INNER JOIN dim_date AS fq_mature

    ON fq_mature.date_day = DATEADD(DAY, 45, dedup.date_day)
  GROUP BY ALL

),

closed_won_opps AS (

  SELECT
    date_actual,
    close_month                                   AS month_year,
    close_fiscal_quarter_name                     AS fiscal_quarter_name,
    close_fiscal_year                             AS fiscal_year,
    NULL                                          AS signup_month,
    NULL                                          AS signup_fiscal_quarter,
    NULL                                          AS trial_mature_month,
    NULL                                          AS trial_mature_fiscal_quarter,
    is_mid_market_plus,
    COALESCE (report_role_level_1 = 'SMB', FALSE) AS smb_flag,
    sales_qualified_source_name,
    CASE
      WHEN sales_qualified_source_name = 'Web Direct Generated' THEN 'Web Direct'
      ELSE 'Sales Assisted'
    END                                           AS web_direct_or_sales_assisted,
    report_role_level_1                           AS role_level_1,
    NULL                                          AS delivery_type,
    NULL                                          AS trials,
    NULL                                          AS trial_goal,
    NULL                                          AS valuable_trials,
    NULL                                          AS valuable_trials_goal,
    NULL                                          AS paying_signup_from_trial,
    NULL                                          AS activations,
    NULL                                          AS activations_goal,
    NULL                                          AS free_signups,
    SUM(new_logo_count)                           AS new_logo_deals--,
  FROM opportunity AS mart_crm_opportunity

  INNER JOIN dim_date

    ON mart_crm_opportunity.close_date = dim_date.date_actual
  WHERE 1 = 1
    AND is_booked_net_arr
    AND close_date >= '2024-02-01'
  GROUP BY 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20

),

ending_union AS (

  SELECT *
  FROM closed_won_opps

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
    ending_union.month_year                               AS first_day_of_month,
    IFF(
      DATEDIFF('day', dim_date.first_day_of_fiscal_quarter, dim_date.date_actual) <= 6,
      dim_date.first_day_of_fiscal_quarter,
      dim_date.first_day_of_week
    )                                                     AS first_day_of_week_modified,
    dim_date.current_fiscal_quarter_name_fy,
    dim_date.current_fiscal_year,
    dim_date.current_first_day_of_fiscal_quarter,
    dim_date.current_first_day_of_month,
    dim_date.current_first_day_of_fiscal_year,
    IFF(
      DATEDIFF('day', dim_date.current_first_day_of_fiscal_quarter, dim_date.current_date_actual) <= 6,
      dim_date.current_first_day_of_fiscal_quarter,
      dim_date.current_first_day_of_week
    )                                                     AS current_first_day_of_week_modified,
    dim_date.current_day_of_fiscal_year,
    dim_date.current_day_of_fiscal_quarter_normalised,
    dim_date.current_day_of_month,
    CURRENT_DATE - current_first_day_of_week_modified     AS current_day_of_week,
    dim_date.day_of_month,
    dim_date.day_of_fiscal_quarter_normalised,
    dim_date.day_of_fiscal_year,
    ending_union.date_actual - first_day_of_week_modified AS day_of_week,
    dim_date.days_in_fiscal_quarter_count,
    dim_date.days_in_month_count,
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
    COALESCE (ending_union.is_mid_market_plus = FALSE
    AND ending_union.role_level_1 = 'SMB', FALSE)         AS base_flag,
    ending_union.delivery_type,
    ending_union.trials,
    ending_union.trial_goal,
    ending_union.valuable_trials,
    ending_union.valuable_trials_goal,
    ending_union.paying_signup_from_trial,
    ending_union.activations,
    ending_union.activations_goal,
    ending_union.free_signups,
    ending_union.new_logo_deals
  FROM ending_union
  LEFT JOIN dim_date
    ON ending_union.date_actual = dim_date.date_actual
  WHERE month_year < '2026-03-01'
  ORDER BY date_actual

)

SELECT *
FROM final
