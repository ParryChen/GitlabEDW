{{ config({
    "schema": "analytics",
    "post-hook": "grant select on {{this}} to role reporter"
    })
}}

WITH months AS (

    SELECT DISTINCT
      first_day_of_month AS skeleton_month
    FROM {{ ref('date_details') }}
    WHERE first_day_of_month < CURRENT_DATE

), groups AS (

    SELECT
      namespace_id AS group_id,
      DATE_TRUNC(month, namespace_created_at) AS group_created_at_month
    FROM {{ ref('gitlab_dotcom_namespaces') }}
    WHERE namespace_type = 'group'

-- ), group_members AS (
--     SELECT
--       members.member_id,
--       groups.group_id,
--       members.user_id
--     FROM groups
--     LEFT JOIN {{ ref('gitlab_dotcom_members') }} AS members
--       ON groups.namespace_id = members.source_id
--         AND source_type = 'Namespace'
--         -- I AM NOT SURE ABOUT THIS CONDITION
--         -- DIFFERENCE BETWEEN GROUP MEMBER AND PROJECT MEMBER
--         AND members.type = 'GroupMember'
), skeleton AS ( -- Create a framework of one row per group per month (after their creation date)
    SELECT
      groups.group_id,
      groups.group_created_at_month,
      months.skeleton_month,
      DATEDIFF(month, groups.group_created_at_month, months.skeleton_month) AS months_since_creation_date
    FROM groups
      LEFT JOIN months
        ON DATE_TRUNC('month', group_created_at_month) <= months.skeleton_month

), audit_events AS (

    SELECT
      entity_id AS group_id,
      DATE_TRUNC(month, audit_event_created_at)  AS audit_event_month,
      COUNT(*)                                   AS audit_events_count
    FROM {{ ref('gitlab_dotcom_audit_events') }}
    WHERE entity_type = 'Group'
    GROUP BY 1,2
), joined AS (
    SELECT
      skeleton.group_id,
      skeleton.group_created_at_month,
      skeleton.skeleton_month                       AS audit_event_month,
      skeleton.months_since_creation_date,
      COALESCE(audit_events.audit_events_count, 0)  AS audit_events_count,
      IFF(audit_events_count > 0, TRUE, FALSE)      AS group_was_active_in_month
    FROM skeleton
    LEFT JOIN audit_events
      ON skeleton.group_id = audit_events.group_id
        AND skeleton.skeleton_month = audit_events.audit_event_month
)
SELECT *
FROM joined
