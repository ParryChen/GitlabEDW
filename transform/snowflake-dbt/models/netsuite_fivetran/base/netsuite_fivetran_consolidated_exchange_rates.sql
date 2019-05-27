with source AS (
    SELECT *
    FROM {{ source('netsuite_fivetran', 'consolidated_exchange_rates') }}

), renamed AS (

    SELECT *
    FROM source

)

SELECT *
FROM renamed
