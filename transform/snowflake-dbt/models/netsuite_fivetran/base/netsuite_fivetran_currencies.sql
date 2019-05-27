with source AS (
    SELECT *
    FROM {{ source('netsuite_fivetran', 'currencies') }}

), renamed AS (

    SELECT *
    FROM source

)

SELECT *
FROM renamed
