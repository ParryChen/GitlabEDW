with source AS (
    SELECT *
    FROM {{ source('netsuite_fivetran', 'transaction_lines') }}

), renamed AS (

    SELECT *
    FROM source

)

SELECT *
FROM renamed
