{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH source AS (

    SELECT *
    FROM {{ ref('netsuite_transactions_source') }}

)

SELECT *
FROM source