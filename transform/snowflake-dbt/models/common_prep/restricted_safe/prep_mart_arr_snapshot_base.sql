{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH base AS (

    SELECT *
    FROM {{ ref('mart_arr_snapshot') }}
    
)

SELECT *
FROM base
