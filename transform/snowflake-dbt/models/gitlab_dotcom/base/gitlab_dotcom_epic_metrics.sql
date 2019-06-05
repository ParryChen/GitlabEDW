-- disabled model until the data starts flowing in (the source table is missing from tap_postgres)
{{
  config(
    enabled = false
  )
}}

WITH source AS (

	SELECT *
  FROM {{ source('gitlab_dotcom', 'epic_metrics') }}

), renamed AS (

    SELECT
      epic_id :: integer                    as epic_id,
      created_at :: timestamp               as epic_metrics_created_at,
      updated_at :: timestamp               as epic_metrics_updated_at

    FROM source


)


SELECT DISTINCT *
FROM renamed