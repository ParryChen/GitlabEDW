/*
Trial and opportunity data report combining trial signups, opportunity targets,
and closed won deals for marketing and sales analysis
*/

{{ simple_cte([
    ('opportunity', 'mart_crm_opportunity'),
    ('rpt_plg_funnel', 'rpt_plg_funnel'),
    ('dim_date', 'dim_date')
]) }},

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
    ping_deployment_type,
    COUNT(DISTINCT IFF(source_type = 'Trial', identifier_to_aggregate, NULL))                AS trials,
    NULL                                                                                 AS trial_goal,
    COUNT(
      DISTINCT
      IFF(
        source_type = 'Trial' AND namespace_contains_valuable_signup = TRUE,
        identifier_to_aggregate, NULL
      )
    )                                                                                    AS valuable_trials,
    NULL                                                                                 AS valuable_trials_goal,
    NULL                                                                                 AS paying_signup_from_trial,
    COUNT(DISTINCT IFF(has_team_activation = TRUE, identifier_to_aggregate, NULL)) AS activations,
    NULL                                                                                 AS activations_goal,
    COUNT(DISTINCT IFF(source_type = 'Free', identifier_to_aggregate, NULL))                AS free_signups,
    NULL                                                                                 AS new_logo_deals,
    COUNT(
      DISTINCT IFF(source_type='Free' AND namespace_contains_valuable_signup = TRUE, 
                  identifier_to_aggregate,
                  NULL))                                                                 AS free_valuable_signups,
    COUNT(
      DISTINCT IFF(source_type='Trial' AND namespace_contains_valuable_signup = TRUE, 
                  identifier_to_aggregate,
                  NULL))                                                                 AS trial_valuable_signups,
    COUNT(
      DISTINCT IFF(namespace_contains_valuable_signup = TRUE, 
                  identifier_to_aggregate,
                  NULL))                                                                 AS total_valuable_signups,
    COUNT(
      DISTINCT IFF(source_type='Free' AND namespace_contains_valuable_signup = TRUE AND HAS_TEAM_ACTIVATION = TRUE, 
                  identifier_to_aggregate,
                  NULL))                                                                 AS free_valuable_activations,
    COUNT(
      DISTINCT IFF(source_type='Trial' AND namespace_contains_valuable_signup = TRUE AND HAS_TEAM_ACTIVATION = TRUE, 
                  identifier_to_aggregate,
                  NULL))                                                                 AS trial_valuable_activations,
    COUNT(
      DISTINCT IFF(namespace_contains_valuable_signup = TRUE AND HAS_TEAM_ACTIVATION = TRUE, 
                  identifier_to_aggregate,
                  NULL))                                                                 AS total_valuable_activations
                  
  FROM rpt_plg_funnel
  INNER JOIN dim_date
    ON date_day = dim_date.date_day
  INNER JOIN dim_date AS fq_mature
    ON fq_mature.date_day = DATEADD(DAY, 45, date_day)
  WHERE
  namespace_type = 'Group'
  OR 
  namespace_type IS NULL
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
    NULL                                          AS deployment_type,
    NULL                                          AS trials,
    NULL                                          AS trial_goal,
    NULL                                          AS valuable_trials,
    NULL                                          AS valuable_trials_goal,
    NULL                                          AS paying_signup_from_trial,
    NULL                                          AS activations,
    NULL                                          AS activations_goal,
    NULL                                          AS free_signups,
    SUM(new_logo_count)                           AS new_logo_deals,
    NULL                                          AS free_valuable_signups,
    NULL                                          AS trial_valuable_signups,
    NULL                                          AS total_valuable_signups,
    NULL                                          AS free_valuable_activations,
    NULL                                          AS trial_valuable_activations,
    NULL                                          AS total_valuable_activations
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
    ending_union.deployment_type,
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
