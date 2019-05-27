with source AS (
    SELECT *
    FROM {{ source('netsuite_fivetran', 'departments') }}

), renamed AS (

    SELECT *
    FROM source

)

SELECT *
FROM renamed
