WITH source AS (

    SELECT *
    FROM {{ ref('contract_source') }}

)

SELECT *
FROM source