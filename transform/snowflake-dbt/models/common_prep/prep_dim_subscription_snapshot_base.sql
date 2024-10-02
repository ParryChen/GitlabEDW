{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH base AS (

    SELECT *
    FROM {{ source('snapshots', 'dim_subscription_snapshot') }}
    
)

SELECT *
FROM base
