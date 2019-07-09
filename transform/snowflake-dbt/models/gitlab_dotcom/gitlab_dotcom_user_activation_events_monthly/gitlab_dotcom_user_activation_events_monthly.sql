{{ config({
    "schema": "analytics",
    "post-hook": "grant select on {{this}} to role reporter"
    })
}}

WITH issue_created AS (

  SELECT *
  FROM {{ ref('gitlab_dotcom_user_issue_created_monthly')}}

), merge_request_created AS (

  SELECT *
  FROM {{ ref('gitlab_dotcom_user_merge_request_created_monthly')}}

), project_created AS (

  SELECT *
  FROM {{ ref('gitlab_dotcom_user_project_created_monthly')}}

), unioned AS (

  {{ dbt_utils.union_tables(
    tables=[issue_created, merge_request_created]
  )
  }}
)

SELECT *
FROM unioned
