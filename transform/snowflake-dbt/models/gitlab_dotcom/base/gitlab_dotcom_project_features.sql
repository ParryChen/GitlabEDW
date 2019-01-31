WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.project_features
  WHERE NOT id ilike 'id'

), renamed AS (

    SELECT

      CAST(id as integer)                                     as project_feature_id,
      CAST(project_id as integer)                             as project_id,
      CAST(merge_requests_access_level as integer)            as merge_requests_access_level,
      CAST(issues_access_level as integer)                    as issues_access_level,
      CAST(wiki_access_level as integer)                      as wiki_access_level,
      CAST(snippets_access_level as integer)                  as snippets_access_level,
      CAST(builds_access_level as integer)                    as builds_access_level,
      CAST(repository_access_level as integer)                as repository_access_level,
      CAST(created_at as timestamp)                           as project_features_created_at,
      CAST(updated_at as timestamp)                           as project_features_updated_at

    FROM source


)

SELECT *
FROM renamed