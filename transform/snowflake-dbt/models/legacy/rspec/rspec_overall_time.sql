{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH source AS (

    SELECT *
    FROM {{ ref('rspec_overall_time_source') }}

)


SELECT *
FROM source

