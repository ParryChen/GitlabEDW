WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.label_priorities
	WHERE id != 'id'

), renamed AS (

    SELECT

      TRY_CAST(id as integer)                                 as label_priority_id,
      TRY_CAST(project_id as integer)                         as project_id,
      TRY_CAST(label_id as integer)                           as label_id,
      TRY_CAST(priority as integer)                           as priority,
      TRY_CAST(created_at as timestamp)                       as label_priority_created_at,
      TRY_CAST(updated_at as timestamp)                       as label_priority_updated_at


    FROM source


)

SELECT *
FROM renamed