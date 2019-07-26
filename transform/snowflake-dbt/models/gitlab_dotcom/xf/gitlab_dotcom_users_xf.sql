{{ config({
    "schema": "analytics"
    })
}}

WITH members AS (

  SELECT *
  FROM {{ ref('gitlab_dotcom_members') }}

)

, groups AS  (

  SELECT *
  FROM {{ ref('gitlab_dotcom_groups_xf') }}

)

, namespaces AS  (

  SELECT *
  FROM {{ ref('gitlab_dotcom_namespaces_xf') }}

)

, projects AS  (

  SELECT *
  FROM {{ ref('gitlab_dotcom_projects_xf') }}

)

, users AS (

  SELECT *
  FROM {{ ref('gitlab_dotcom_users') }}

)

, group_members AS (
  -- if a group is public, gold plan but not proper subscription
  -- otherwise inherits

  SELECT
    members.user_id,
    groups.group_id,
    namespaces.plan_id,
    namespaces.visibility_level,
    CASE
      WHEN namespaces.visibility_level = 'Private'
        THEN namespaces.plan_id
      ELSE NULL
    END AS inherited_subscription_plan_id

  FROM members
  LEFT JOIN groups
    ON members.source_id = groups.group_id
  LEFT JOIN namespaces
    ON groups.group_id = namespaces.namespace_id
  WHERE member_type = 'GroupMember'
    AND namespaces.namespace_plan_is_paid
    AND (members.expires_at >= CURRENT_DATE OR members.expires_at IS NULL)
)

, project_members AS (
  -- if project belongs to group apply same rules as above
  -- if prroject is public no subscription inherited
  -- if project belongs to personal namespace. never apply any subscriptions

    SELECT
      members.user_id,
      projects.project_id,
      projects.visibility_level AS project_visibility_level,
      namespaces.plan_id,
      namespaces.visibility_level AS namespace_visibility_level,
      namespaces.namespace_type,
      CASE
        WHEN namespaces.namespace_type = 'Group'
          AND namespaces.visibility_level = 'Private'
          THEN namespaces.plan_id
        WHEN namespaces.namespace_type IS NULL
          THEN NULL
        ELSE NULL
      END AS inherited_subscription_plan_id

    FROM members
    LEFT JOIN projects
      ON members.source_id = projects.project_id
    LEFT JOIN namespaces
      ON projects.namespace_id = namespaces.namespace_id
    WHERE members.member_type = 'ProjectMember'
      AND namespaces.namespace_plan_is_paid
      AND (members.expires_at >= CURRENT_DATE OR members.expires_at IS NULL)

)

, user_namespace_subscriptions AS (

  SELECT
    owner_id AS user_id,
    plan_id
  FROM namespaces
  WHERE namespace_type IS NULL
    AND namespace_plan_is_paid
)

, user_paid_subscription_plan_lk AS (

  (

    SELECT
      user_id,
      inherited_subscription_plan_id

    FROM group_members

  )

  UNION

  (

    SELECT
      user_id,
      inherited_subscription_plan_id

    FROM project_members

  )

  UNION

  (

    SELECT
      user_id,
      plan_id

    FROM user_namespace_subscriptions

  )

)

, highest_paid_subscription_plan AS (

  SELECT
    user_id,
    MAX(inherited_subscription_plan_id) AS highest_paid_subscription_plan_id

  FROM user_paid_subscription_plan_lk
  GROUP BY 1

)
, joined AS (
  SELECT
    users.*,
    TIMESTAMPDIFF(DAYS, user_created_at, last_activity_on)                       AS days_active,
    TIMESTAMPDIFF(DAYS, user_created_at, CURRENT_TIMESTAMP(2))                   AS account_age,
    CASE
      WHEN account_age <= 1 THEN '1 - 1 day or less'
      WHEN account_age <= 7 THEN '2 - 2 to 7 days'
      WHEN account_age <= 14 THEN '3 - 8 to 14 days'
      WHEN account_age <= 30 THEN '4 - 15 to 30 days'
      WHEN account_age <= 60 THEN '5 - 31 to 60 days'
      WHEN account_age > 60 THEN '6 - Over 60 days'
    END                                                                          AS account_age_cohort,
    highest_paid_subscription_plan.highest_paid_subscription_plan_id,
    highest_paid_subscription_plan.highest_paid_subscription_plan_id IS NOT NULL AS is_paid_user

  FROM {{ref('gitlab_dotcom_users')}} AS users
  LEFT JOIN highest_paid_subscription_plan
    ON users.user_id = highest_paid_subscription_plan.user_id

)

SELECT *
FROM users
