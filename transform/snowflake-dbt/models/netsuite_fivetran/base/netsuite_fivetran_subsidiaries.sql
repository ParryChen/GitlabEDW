with source AS (
    SELECT *
    FROM {{ source('netsuite_fivetran', 'subsidiaries') }}

), renamed AS (

    SELECT *
    FROM source

)

SELECT *
FROM renamed
