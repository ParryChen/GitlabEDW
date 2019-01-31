WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.project_auto_devops
  WHERE NOT project_id ilike 'project_id'

), renamed AS (

    SELECT

      CAST(project_id as integer)                as project_id,
      CAST(created_at as timestamp)                          as project_auto_devops_created_at,
      CAST(updated_at as timestamp)                          as project_auto_devops_updated_at,
      CAST(enabled as boolean)           as auto_devops_enabled

    FROM source

)

SELECT *
FROM renamed