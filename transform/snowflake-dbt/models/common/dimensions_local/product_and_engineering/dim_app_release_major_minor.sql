{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH base AS (

    SELECT *
    FROM {{ ref('prep_app_release_major_minor') }}

)

SELECT *
FROM base
