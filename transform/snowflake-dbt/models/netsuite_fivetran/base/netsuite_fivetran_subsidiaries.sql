with source AS (
    SELECT *
    FROM {{ source('netsuite_fivetran', 'subsidiaries') }}

), renamed AS (

    SELECT subsidiary_id,
          full_name as subsidiary_full_name,
          name as subsidiary_name,

          base_currency_id,

          isinactive::boolean as is_subsidiary_inactive,
          is_elimination::boolean AS is_elimination_subsidiary
          
    FROM source

)

SELECT *
FROM renamed
