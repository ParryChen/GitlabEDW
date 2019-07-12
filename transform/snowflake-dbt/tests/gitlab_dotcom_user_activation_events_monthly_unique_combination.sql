-- Fail if there are duplicated rows for the tuple (user_id, activity_name, event_month)

WITH row_count_calc AS (

SELECT
  user_id,
  activity_name,
  event_month,
  COUNT(*) AS row_count

FROM {{ ref('gitlab_dotcom_user_activation_events_monthly') }}
GROUP BY 1,2,3

)

SELECT *
FROM row_count_calc
WHERE row_count > 1
