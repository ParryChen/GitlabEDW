{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH source AS (

    SELECT *
    FROM {{ ref('sfdc_campaign_member_source') }}
    WHERE is_deleted = FALSE

)

SELECT *
FROM source

