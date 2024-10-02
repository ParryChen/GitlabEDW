{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}


SELECT *
FROM {{ source('snowflake_account_usage','databases') }}