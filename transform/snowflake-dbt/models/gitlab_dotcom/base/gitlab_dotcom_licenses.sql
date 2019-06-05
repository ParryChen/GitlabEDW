-- disabled model until the data starts flowing in (the source table is missing from tap_postgres)
{{
  config(
    enabled = false
  )
}}

WITH source AS (

	SELECT *
  FROM {{ source('gitlab_dotcom', 'licenses') }}

), renamed AS (

    SELECT

      id :: integer                                 as license_id,
      created_at :: timestamp                       as license_created_at,
      updated_at :: timestamp                       as license_updated_at

    FROM source


)

SELECT DISTINCT *
FROM renamed