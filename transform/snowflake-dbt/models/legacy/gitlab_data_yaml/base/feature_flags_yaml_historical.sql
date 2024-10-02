{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH source AS (

    SELECT *
    FROM {{ ref('feature_flags_source') }}

), filtered AS (

    SELECT *
    FROM source
    WHERE rank = 1

)

SELECT *
FROM filtered
