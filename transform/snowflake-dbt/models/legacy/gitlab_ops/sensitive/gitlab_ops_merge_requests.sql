{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH source AS (

    SELECT *
    FROM {{ ref('gitlab_ops_merge_requests_source') }}

)

SELECT *
FROM source
