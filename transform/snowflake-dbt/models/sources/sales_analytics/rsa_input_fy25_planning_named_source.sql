{{
    config(
        materialized='table',
      snowflake_warehouse="lab_transforming_xs"
    )
}}

WITH source AS (
  SELECT * FROM {{ source('sales_analytics', 'input_fy25_planning_named') }}
)

SELECT *
FROM source
