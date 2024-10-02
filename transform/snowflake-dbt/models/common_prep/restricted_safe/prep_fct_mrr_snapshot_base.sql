{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH base AS (

    SELECT *
    FROM {{ source('snapshots', 'fct_mrr_snapshot') }}
    
)

SELECT *
FROM base
