WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.project_group_links
  WHERE NOT id ilike 'id'

), renamed AS (

    SELECT

      CAST(id as integer)                                     as project_group_link_id,
      CAST(project_id as integer)                             as project_id,
      CAST(group_id as integer)                               as group_id,
      CAST(group_access as integer)                           as group_access,
      CAST(created_at as timestamp)                           as project_features_created_at,
      CAST(updated_at as timestamp)                           as project_features_updated_at,
      TRY_CAST(updated_at as timestamp)                       as expires_at

    FROM source


)

SELECT *
FROM renamed