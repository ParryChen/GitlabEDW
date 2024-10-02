{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH source AS (

    SELECT *
    FROM {{ ref('netsuite_accounting_periods_source') }}

)

SELECT *
FROM source
