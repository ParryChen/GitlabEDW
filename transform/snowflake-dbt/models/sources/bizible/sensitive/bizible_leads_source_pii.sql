{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH source AS (

    SELECT {{ nohash_sensitive_columns('bizible_leads_source', 'lead_id') }}
    FROM {{ ref('bizible_leads_source') }}

)

SELECT *
FROM source