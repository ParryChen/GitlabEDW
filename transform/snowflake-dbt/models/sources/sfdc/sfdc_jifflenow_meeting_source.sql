WITH source AS (

    SELECT *
    FROM {{ source('salesforce', 'jiffle__Meeting__c') }}

), renamed AS (
    SELECT
*

    FROM source
)
SELECT *
FROM renamed
