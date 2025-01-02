
WITH base AS (

    SELECT *
    FROM {{ source('saas_usage_ping', 'internal_events_namespace_filter_keys') }}

    QUALIFY ROW_NUMBER() OVER (PARTITION BY property_name, filter_name ORDER BY _uploaded_at DESC) = 1

)

    SELECT
     property_name,
     filter_name
    FROM base
