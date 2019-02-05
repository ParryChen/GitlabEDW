WITH source AS (

	SELECT DISTINCT user_id, project_id, access_level
	FROM raw.gitlab_dotcom.project_authorizations

), renamed AS (

    SELECT

      md5(user_id || project_id || access_level) as user_project_access_relation_id,
      user_id :: integer                         as user_id,
      project_id :: integer                      as project_id,
      access_level :: integer                    as access_level

    FROM source

)

SELECT *
FROM renamed