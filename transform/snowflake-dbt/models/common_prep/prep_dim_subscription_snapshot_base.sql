{{ config(
    snowflake_warehouse="lab_transforming_l"
) }}

WITH base AS (

    SELECT *
    FROM {{ source('snapshots', 'dim_subscription_snapshot') }}
    
)

SELECT *
FROM base
