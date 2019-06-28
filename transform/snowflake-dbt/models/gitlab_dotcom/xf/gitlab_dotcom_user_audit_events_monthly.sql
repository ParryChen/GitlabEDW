{{ config({
    "schema": "analytics",
    "post-hook": "grant select on {{this}} to role reporter"
    })
}}

WITH months AS ( -- Generate a series of every month
  
    SELECT
      DATEADD('month', '-' || SEQ4(), DATE_TRUNC('month', CURRENT_DATE())) AS skeleton_month
    FROM TABLE (GENERATOR(ROWCOUNT => 300))

), users AS (

    SELECT
      user_id,
      DATE_TRUNC(month, user_created_at) AS user_created_at_month
    FROM {{ref('gitlab_dotcom_users')}}

), skeleton AS ( -- Create a framework of one row per user per month (after their creation date)
    SELECT
      users.user_id,
      users.user_created_at_month,
      months.skeleton_month,
      DATEDIFF(month, users.user_created_at_month, months.skeleton_month) AS period
    FROM users
      LEFT JOIN months
        ON DATE_TRUNC('month', user_created_at_month) <= months.skeleton_month
  
), audit_events AS (

    SELECT
      author_id,
      DATE_TRUNC(month, audit_event_created_at)  AS audit_event_month,
      COUNT(*)                                   AS audit_events_count
    FROM {{ref('gitlab_dotcom_audit_events')}}
    GROUP BY 1,2

), joined AS (

    SELECT
      skeleton.user_id,
      skeleton.user_created_at_month,
      skeleton.skeleton_month                                AS audit_event_month,
      skeleton.period, 
      COALESCE(audit_events.audit_events_count, 0)           AS audit_events_count,
      IFF(audit_events.audit_events_count > 0, TRUE, FALSE)  AS user_was_active_in_month
    FROM skeleton
      LEFT JOIN audit_events
        ON skeleton.user_id = audit_events.author_id
        AND skeleton.skeleton_month = audit_events.audit_event_month
    ORDER BY 
      skeleton.user_id,
      skeleton.skeleton_month

)

SELECT * 
FROM joined
