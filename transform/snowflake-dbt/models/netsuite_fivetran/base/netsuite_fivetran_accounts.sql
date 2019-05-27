with source AS (
    SELECT *
    FROM {{ source('netsuite_fivetran', 'accounts') }}

), renamed AS (

    SELECT *
    FROM source

)

SELECT *
FROM renamed
