WITH source AS (

    SELECT *
    FROM {{ source('sheetload', 'sfdc_source_buckets') }}

), renamed AS (

    SELECT
        lead_source::VARCHAR                 AS lead_source,
        source_buckets::VARCHAR              AS source_buckets,
        net_new_source_categories::VARCHAR   AS net_new_source_categories
    FROM source

)

SELECT *
FROM renamed