WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.project_mirror_data
  WHERE NOT id ilike 'id'


), renamed AS (

    SELECT

      CAST(id as integer)                                     as project_mirror_data_id,
      CAST(project_id as integer)                             as project_id,
      CAST(retry_count as integer)                            as retry_count,
      CAST(last_update_started_at as timestamp)               as last_update_started_at,
      CAST(last_update_scheduled_at as timestamp)             as last_update_scheduled_at,
      CAST(next_execution_timestamp as timestamp)             as next_execution_timestamp



    FROM source


)

SELECT *
FROM renamed