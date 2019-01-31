WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.boards
  WHERE NOT id ilike 'id'
  
), renamed AS (

    SELECT
      CAST(id as integer)             as board_id,
      CAST(project_id as integer)     as project_id,
      CAST(created_at as timestamp)   as board_created_at,
      CAST(updated_at as timestamp)   as board_updated_at,
      CAST(milestone_id as integer)   as milestone_id,
      CAST(group_id as integer)       as group_id,
      CAST(weight as integer)         as weight

    FROM source


)

SELECT *
FROM renamed