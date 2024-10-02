{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH source AS (

    SELECT *
    FROM {{ source('monte_carlo_prod_insights', 'monitor_issues_and_solutions') }}

), renamed AS (

    SELECT
     *
    FROM source

)

SELECT *
FROM renamed