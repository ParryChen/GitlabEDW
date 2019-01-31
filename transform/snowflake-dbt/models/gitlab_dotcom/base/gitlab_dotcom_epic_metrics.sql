WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.epic_metrics

), renamed AS (

    SELECT
      CAST(epic_id as integer)                    as epic_id,
      CAST(created_at as timestamp)               as epic_metrics_created_at,
	    CAST(updated_at as timestamp)               as epic_metrics_updated_at,
	    to_timestamp(cast(_updated_at as int))      as epic_metrics_last_updated

    FROM source


)

SELECT *
FROM renamed