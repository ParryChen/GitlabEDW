{{
    config(
        materialized='table',
      snowflake_warehouse="lab_transforming_xs"
    )
}}

WITH source AS (
  SELECT * FROM {{ source('sales_analytics', 'fy25_bob_account') }}
)

SELECT *
FROM source
