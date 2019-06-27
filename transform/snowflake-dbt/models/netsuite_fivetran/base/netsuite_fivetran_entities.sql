WITH source AS (

    SELECT *
    FROM {{ source('netsuite_fivetran', 'entity') }}

)

SELECT entity_id,
       full_name as entity_name

FROM  source