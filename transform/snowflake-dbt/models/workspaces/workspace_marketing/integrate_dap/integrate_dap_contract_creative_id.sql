WITH source AS (

    SELECT *
    FROM {{ ref('contract_creative_id_source') }}

)

SELECT *
FROM source