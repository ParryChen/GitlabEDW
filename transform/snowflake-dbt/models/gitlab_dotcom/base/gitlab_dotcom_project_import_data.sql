WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.project_import_data
	WHERE LOWER(id) != 'id'

), renamed AS (

    SELECT

      id :: integer                      as project_group_link_id,
      project_id :: integer              as project_id

    FROM source


)

SELECT *
FROM renamed