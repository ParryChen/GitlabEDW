{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH source AS (

    SELECT {{ nohash_sensitive_columns('bizible_contacts_source', 'contact_id') }}
    FROM {{ ref('bizible_contacts_source') }}

)

SELECT *
FROM source