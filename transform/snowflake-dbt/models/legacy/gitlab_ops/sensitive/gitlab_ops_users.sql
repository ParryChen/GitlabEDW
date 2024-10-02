{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH source AS (

    SELECT *
    FROM {{ ref('gitlab_ops_users_source') }}

)

SELECT *
FROM source
