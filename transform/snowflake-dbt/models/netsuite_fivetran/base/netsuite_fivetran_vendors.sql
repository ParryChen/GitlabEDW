with source AS (
    SELECT *
    FROM {{ source('netsuite_fivetran', 'vendors') }}

), renamed AS (

    SELECT *
    FROM source

)

SELECT *
FROM renamed
