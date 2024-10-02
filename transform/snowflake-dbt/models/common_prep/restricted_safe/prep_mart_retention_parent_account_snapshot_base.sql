{{ config(
    snowflake_warehouse="lab_transforming_l"
) }}

WITH base AS (

    SELECT *
    FROM {{ source('snapshots', 'mart_retention_parent_account_snapshot') }}
    
)

SELECT *
FROM base
