WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.label_priorities
	WHERE LOWER(id) != 'id'

), renamed AS (

    SELECT

      CAST(id as integer)                                 as label_priority_id,
      CAST(project_id as integer)                         as project_id,
      CAST(label_id as integer)                           as label_id,
      CAST(priority as integer)                           as priority,
      CAST(created_at as timestamp)                       as label_priority_created_at,
      CAST(updated_at as timestamp)                       as label_priority_updated_at


    FROM source


)

SELECT *
FROM renamed