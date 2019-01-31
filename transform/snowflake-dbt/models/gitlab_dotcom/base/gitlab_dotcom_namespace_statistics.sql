WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.namespace_statistics
  WHERE NOT id ilike 'id'

), renamed AS (

    SELECT

      CAST(id as integer)                                     as namespace_statistics_id,
      CAST(namespace_id as integer)                           as namespace_id,
      CAST(shared_runners_seconds as integer)                 as shared_runners_seconds,
      CAST(shared_runners_seconds_last_reset as timestamp)    as shared_runners_seconds_last_reset

    FROM source


)

SELECT *
FROM renamed
