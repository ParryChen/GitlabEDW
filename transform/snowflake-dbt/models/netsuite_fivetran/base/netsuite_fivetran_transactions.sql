with source AS (
    SELECT *
    FROM {{ source('netsuite_fivetran', 'transactions') }}

), renamed AS (

    SELECT *
    FROM source

)

SELECT *
FROM renamed
