{{ config({
    "schema": "analytics",
    "post-hook": "grant select on {{this}} to role reporter"
    })
}}

WITH source AS (

	SELECT *
  FROM {{ source('gitlab_dotcom', 'milestones') }}

), renamed AS (

    SELECT

      id :: integer                           as milestone_id,
      project_id::integer                     as project_id,
      group_id::integer                       as group_id,
      start_date::date                        as start_date,
      due_date::date                          as due_date,
      state                                   as milestone_status,

      created_at :: timestamp                 as milestone_created_at,
      updated_at :: timestamp                 as milestone_updated_at

    FROM source


)

SELECT DISTINCT *
FROM renamed