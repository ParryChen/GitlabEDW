WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.project_statistics
  WHERE NOT id ilike 'id'

), renamed AS (

    SELECT

      CAST(id as integer)                                     as project_mirror_data_id,
      CAST(project_id as integer)                             as project_id,
      CAST(namespace_id as integer)                           as namespace_id,
      CAST(commit_count as integer)                           as commit_count,
      CAST(storage_size as integer)                           as storage_size,
      CAST(repository_size as integer)                        as repository_size,
      CAST(lfs_objects_size as integer)                       as lfs_objects_size,
      CAST(build_artifacts_size as integer)                   as build_artifacts_size,
      CAST(shared_runners_seconds as integer)                 as shared_runners_seconds,

      CAST(shared_runners_seconds_last_reset as timestamp)    as last_update_started_at



    FROM source


)

SELECT *
FROM renamed