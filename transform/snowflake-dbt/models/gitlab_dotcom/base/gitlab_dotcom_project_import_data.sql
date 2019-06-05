-- disabled model until the data starts flowing in (the source table is missing from tap_postgres)
{{
  config(
    enabled = false
  )
}}

WITH source AS (

	SELECT *
  FROM {{ source('gitlab_dotcom', 'project_import_data') }}

), renamed AS (

    SELECT

      id :: integer                      as project_import_relation_id,
      project_id :: integer              as project_id

    FROM source


)

SELECT DISTINCT *
FROM renamed