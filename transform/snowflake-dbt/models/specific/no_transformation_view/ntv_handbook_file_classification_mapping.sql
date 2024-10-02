{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH source AS (
  SELECT *
  FROM {{ ref('handbook_file_classification_mapping') }}
)

SELECT *
FROM source
