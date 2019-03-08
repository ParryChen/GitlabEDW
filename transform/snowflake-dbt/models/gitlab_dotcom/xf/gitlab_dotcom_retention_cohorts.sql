WITH users AS (
  SELECT *
  FROM {{ref('gitlab_dotcom_users')}}

), cohorting AS (

  SELECT user_id,
         date_trunc(DAY, user_created_at) AS cohort_date,
         TIMESTAMPDIFF(MONTHS,user_created_at,last_activity_on) AS period
  FROM users
)

SELECT DATE_TRUNC('MONTH', cohorting.cohort_date) as cohort_date,
       cohorting.period,
       COUNT(DISTINCT cohorting.user_id) AS active_in_period,
       COUNT(DISTINCT base_cohort.user_id) AS base_cohort,
       active_in_period/base_cohort :: FLOAT AS retention

FROM cohorting
JOIN cohorting AS base_cohort
ON cohorting.cohort_date = base_cohort.cohort_date AND base_cohort.period = 0
WHERE cohorting.period IS NOT NULL
AND cohorting.period >= 0
GROUP BY 1, 2
ORDER BY cohort_date DESC