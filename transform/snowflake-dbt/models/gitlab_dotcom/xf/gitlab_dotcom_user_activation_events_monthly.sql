{{ config({
    "schema": "analytics",
    "post-hook": "grant select on {{this}} to role reporter"
    })
}}

--TODO
--TODO `projects_created` FROM `gitlab_dotcom_projects` => projects
--TODO `issue_created` FROM `gitlab_dotcom_issues` => issues
--TODO `mr_opened` FROM `gitlab_dotcom_merge_requests` => MR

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
      months.skeleton_month,
      DATEDIFF(month, users.user_created_at_month, months.skeleton_month) AS months_since_join_date
    FROM users
    LEFT JOIN months
      ON DATE_TRUNC('month', user_created_at_month) <= months.skeleton_month

), projects AS (

    SELECT
      projects.creator_id AS author_id,
      DATE_TRUNC('month', projects.project_created_at) AS event_month,
      'project_created' AS activity_name,
      COUNT(*) AS events_count

    FROM {{ ref('gitlab_dotcom_projects') }} AS projects
    GROUP BY 1,2

), issues AS (

    SELECT
      issues.author_id,
      DATE_TRUNC('month', issues.issue_created_at) AS event_month,
      'issue_created' AS activity_name,
      COUNT(*) AS events_count

      FROM {{ ref('gitlab_dotcom_issues') }} AS issues
      GROUP BY 1,2,3

), merge_requests AS (

    SELECT
      mr.author_id,
      DATE_TRUNC('month', mr.merge_request_created_at) AS event_month,
      'mr_opened' AS activity_name,
      COUNT(*) AS events_count

    FROM {{ ref('gitlab_dotcom_merge_requests') }} AS mr
    GROUP BY 1,2,3

), unioned_events AS (
    (

      SELECT *
      FROM projects

    )
    UNION ALL
    (

      SELECT *
      FROM issues
    )
    UNION ALL
    (

      SELECT *
      FROM merge_requests
    )
), skeleton_with_unioned_events AS (

SELECT
  skeleton.user_id,
  skeleton.user_created_at_month,
  skeleton.skeleton_month                                AS event_month,
  skeleton.months_since_join_date,
  unioned_events.activity_name,
  COALESCE(unioned_events.events_count, 0)           AS events_count,
  IFF(unioned_events.events_count > 0, TRUE, FALSE)  AS user_was_active_in_month
FROM skeleton
LEFT JOIN unioned_events
  ON skeleton.user_id = unioned_events.author_id
  AND skeleton.skeleton_month = unioned_events.event_month
ORDER BY
  skeleton.user_id,
  skeleton.skeleton_month

  )

  SELECT *
  FROM skeleton_with_unioned_events
