WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.project_authorizations
  WHERE LOWER(user_id) != 'user_id'

), renamed AS (

    SELECT

      CAST(user_id as integer)                as user_id,
      CAST(project_id as integer)             as project_id,
      CAST(access_level as integer)           as access_level

    FROM source

)

SELECT *
FROM renamed