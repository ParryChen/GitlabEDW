{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH source AS (

    SELECT *
    FROM {{ ref('netsuite_currencies_source') }}

)

SELECT *
FROM source
WHERE is_fivetran_deleted = FALSE