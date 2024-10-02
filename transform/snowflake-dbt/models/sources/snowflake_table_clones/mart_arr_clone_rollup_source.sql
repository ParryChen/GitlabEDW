{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH source AS (

    SELECT *
    FROM {{ source('full_table_clones','mart_arr_rollup') }}

)

SELECT *
FROM source
