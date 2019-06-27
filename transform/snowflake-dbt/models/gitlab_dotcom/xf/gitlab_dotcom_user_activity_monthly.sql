{{ config({
    "schema": "analytics",
    "post-hook": "grant select on {{this}} to role reporter"
    })
}}

WITH users AS (

    SELECT * FROM {{ref('gitlab_dotcom_users')}}

), audit_events AS (

    SELECT * FROM {{ref('gitlab_dotcom_audit_events')}}
    LIMIT 1000
)

SELECT
  * 
FROM users
  LEFT JOIN audit_events
    ON users.user_id = audit_events.user_id