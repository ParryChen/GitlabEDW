{{
    config(
        materialized='table',
      snowflake_warehouse="lab_transforming_xs"
    )
}}

WITH source AS (
  SELECT * FROM {{ source('sales_analytics', 'input_zip_code_to_region') }}
)

SELECT *
FROM source
