{{ config({
    "schema": "analytics",
    "post-hook": "grant select on {{this}} to role reporter"
    })
}}


WITH users AS (

    SELECT 
      *,
      DATEADD(week, 4, user_created_at) AS week_4_timestamp
    FROM {{ref('gitlab_dotcom_users')}}

),

projects AS (

    SELECT * FROM {{ref('gitlab_dotcom_projects')}}

),

issues AS (

    SELECT * FROM {{ref('gitlab_dotcom_issues')}}

),

joined AS (
    SELECT
      users.user_id,
      users.user_created_at,
      COUNT(DISTINCT projects.project_id)                                  AS projects_created_count,
      COUNT(DISTINCT issues.issue_id)                                      AS issues_created_count,
      IFF(projects_created_count + issues_created_count > 0, True, False)  AS was_activated_by_week_4
    FROM users
      LEFT JOIN projects
        ON users.user_id = projects.creator_id
        AND project_created_at BETWEEN users.user_created_at AND users.week_4_timestamp
      LEFT JOIN issues
        ON users.user_id = issues.author_id
        AND issue_created_at BETWEEN users.user_created_at AND users.week_4_timestamp
    {{ dbt_utils.group_by(n=2) }} 
)

SELECT *
FROM joined
