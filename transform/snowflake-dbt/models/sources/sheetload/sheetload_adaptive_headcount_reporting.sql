WITH source AS (

    SELECT *
    FROM {{ source('sheetload', 'adaptive_headcount_reporting') }}

)

SELECT *
FROM source

