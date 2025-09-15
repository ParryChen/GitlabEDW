WITH source AS (

    SELECT *
    FROM {{ ref('list_source') }}

)

SELECT *
FROM source