WITH source AS (

	SELECT *
	FROM raw.gitlab_dotcom.epic_metrics

), renamed AS (

    SELECT
      epic_id,
      created_at                                  as epic_metrics_created_at,
	    updated_at                                  as epic_metrics_updated_at,
	    to_timestamp(cast(_updated_at as int))      as epic_metrics_last_updated

    FROM source


)

SELECT *
FROM renamed