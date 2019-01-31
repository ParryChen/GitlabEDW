WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.project_import_data
  WHERE NOT id ilike 'id'

), renamed AS (

    SELECT

      CAST(id as integer)                                     as project_group_link_id,
      CAST(project_id as integer)                             as project_id

    FROM source


)

SELECT *
FROM renamed