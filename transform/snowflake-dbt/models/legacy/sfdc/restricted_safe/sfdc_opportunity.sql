{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH base AS (

    SELECT *
    FROM {{ ref('sfdc_opportunity_source') }}
     WHERE account_id IS NOT NULL
      AND is_deleted = FALSE

)

SELECT *
FROM base

