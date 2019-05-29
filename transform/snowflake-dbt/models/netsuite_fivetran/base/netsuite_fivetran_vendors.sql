with source AS (
    SELECT *
    FROM {{ source('netsuite_fivetran', 'vendors') }}

), renamed AS (

    SELECT vendor_id,
          companyname             AS vendor_name,
          currency_id,
          represents_subsidiary_id AS subsidiary_id,

          openbalance            AS vendor_balance,
          comments                AS vendor_comments,

          is1099eligible::boolean AS is_1099_eligible,
          isinactive::boolean     AS is_inactive,
          is_person::boolean      AS is_person
          
    FROM source

)

SELECT *
FROM renamed

--CASE WHEN lower(legal_name) LIKE '%gitlab.com%'
--									THEN (first_name || ' ' || last_name)
--							 ELSE legal_name
--							 END AS legal_name
