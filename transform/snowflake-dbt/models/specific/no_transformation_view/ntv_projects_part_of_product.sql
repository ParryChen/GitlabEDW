{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH source AS (
  SELECT * 
  FROM {{ ref('projects_part_of_product') }}
)

SELECT *
FROM source