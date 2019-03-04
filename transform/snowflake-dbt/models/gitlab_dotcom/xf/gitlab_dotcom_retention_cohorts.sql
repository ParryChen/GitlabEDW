WITH users as (
  SELECT * FROM {{ref('gitlab_dotcom_users')}}

), cohorting as (

  SELECT
    user_id,
    date_trunc(DAY, user_created_at) as cohort_date,
    TIMESTAMPDIFF(MONTHS,user_created_at,last_activity_on) as period
  FROM users
)

SELECT
  cohorting.cohort_date,
  cohorting.period,
  COUNT(DISTINCT cohorting.user_id) as active_in_period,
  COUNT(DISTINCT base_cohort.user_id) as base_cohort,
  active_in_period/base_cohort :: float as retention

FROM
  cohorting JOIN cohorting as base_cohort on cohorting.cohort_date = base_cohort.cohort_date and base_cohort.period = 0
WHERE cohorting.period IS NOT NULL
GROUP BY 1, 2
ORDER BY cohort_date DESC