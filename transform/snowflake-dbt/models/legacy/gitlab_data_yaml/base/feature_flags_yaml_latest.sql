{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH source AS (

    SELECT *
    FROM {{ ref('feature_flags_yaml_historical') }}

), max_date AS (

    SELECT *
    FROM source
    WHERE snapshot_date = (SELECT max(snapshot_date) FROM source)

)

SELECT *
FROM max_date
