with source AS (
    SELECT *
    FROM {{ source('netsuite_fivetran', 'customers') }}

), renamed AS (

    SELECT *
    FROM source

)

SELECT *
FROM renamed
