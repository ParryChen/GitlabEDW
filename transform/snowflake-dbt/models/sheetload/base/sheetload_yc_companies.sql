{{ config({
    "schema": "analytics",
    "post-hook": "grant select on {{this}} to role reporter"
    })
}}

WITH source AS (

    SELECT *
    FROM {{ source('sheetload', 'yc_companies') }}

), renamed as (

    SELECT md5("Name"::varchar||"Batch"::varchar) as company_id,
         "Name"::varchar as company_name,
         "Batch"::varchar as yc_batch,
         "Description"::varchar as company_description
    FROM source
)

SELECT *
FROM renamed
