WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.project_authorizations
  WHERE LOWER(user_id) != 'user_id'

), renamed AS (

    SELECT

      user_id :: integer               as user_id,
      project_id :: integer            as project_id,
      access_level :: integer          as access_level

    FROM source

)

SELECT *
FROM renamed