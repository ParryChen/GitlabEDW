{{ config({
    "schema": "analytics",
    "post-hook": "grant select on {{this}} to role reporter"
    })
}}

WITH months AS ( -- Generate a series of every month
  
    SELECT
      DATEADD('month', '-' || SEQ4(), DATE_TRUNC('month', CURRENT_DATE())) AS month
    FROM TABLE (GENERATOR(ROWCOUNT => 200))

), users AS (

    SELECT
      user_id,
      DATE_TRUNC('month', user_created_at) AS user_created_at_month,
      months.month AS activity_month
    FROM {{ref('gitlab_dotcom_users')}}
      LEFT JOIN months
        ON DATE_TRUNC('month', user_created_at) <= months.month

), audit_events AS (

    SELECT
      author_id,
      DATE_TRUNC('month', audit_event_created_at) AS audit_event_month,
      COUNT(*) AS audit_events_count
    FROM {{ref('gitlab_dotcom_audit_events')}}
    GROUP BY 1,2
)

SELECT
  users.user_id,
  users.user_created_at_month,
  users.activity_month,
  COALESCE(audit_events.audit_events_count, 0) AS audit_events_count
FROM users
  LEFT JOIN audit_events
    ON users.user_id = audit_events.author_id
    AND users.activity_month = audit_events.audit_event_month
