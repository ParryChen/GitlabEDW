WITH source AS (

    SELECT *
    FROM {{ source('salesforce', 'jiffle__Meeting_Relations__c') }}

), renamed AS (
    SELECT
*

    FROM source
)
SELECT *
FROM renamed
