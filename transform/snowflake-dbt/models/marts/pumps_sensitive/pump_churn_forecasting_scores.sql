{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

SELECT *
FROM {{ ref('mart_crm_subscription_id') }}