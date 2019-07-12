--Fail if a user doesn't have a row for a specific month after their signup

WITH months AS (

    SELECT DISTINCT
      first_day_of_month AS skeleton_month

    FROM {{ ref('date_details') }}
    WHERE first_day_of_month < CURRENT_DATE

), users AS (

    SELECT
      user_id,
      DATE_TRUNC(month, user_created_at) AS user_created_at_month

    FROM {{ ref('gitlab_dotcom_users') }}

), skeleton AS ( -- Create a framework of one row per user per month (after their creation date)

    SELECT
      users.user_id,
      users.user_created_at_month,
      months.skeleton_month

    FROM users
    LEFT JOIN months
      ON DATE_TRUNC('month', users.user_created_at_month) <= months.skeleton_month

), skeleton_test AS (

    SELECT
    skeleton.user_id AS skeleton_user_id,
    skeleton.skeleton_month AS skeleton_month,
    issue_created.event_month AS issue_created_event_month

    FROM skeleton
    LEFT JOIN {{ ref('gitlab_dotcom_user_issue_created_monthly') }} AS issue_created
      ON skeleton.skeleton_month = issue_created.event_month
        AND skeleton.user_id = issue_created.user_id

)

SELECT
*
FROM skeleton_test
WHERE issue_created_event_month IS NULL
