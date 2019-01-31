WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.milestones
  WHERE NOT id ilike 'id'

), renamed AS (

    SELECT

      CAST(id as integer)        as milestone_id,

      TRY_CAST(project_id as integer)                as project_id,
      TRY_CAST(group_id as integer)                as group_id,

      TRY_CAST(start_date as date)        as start_date,
      TRY_CAST(due_date as date)        as due_date,
      state,

      CAST(created_at as timestamp)            as milestone_created_at,
      CAST(updated_at as timestamp)            as milestone_updated_at

    FROM source


)

SELECT *
FROM renamed