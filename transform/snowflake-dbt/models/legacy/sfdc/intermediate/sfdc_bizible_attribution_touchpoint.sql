{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH source AS (

  SELECT *
  FROM {{ ref('sfdc_bizible_attribution_touchpoint_source') }}
  WHERE is_deleted = FALSE

)

SELECT *
FROM source

