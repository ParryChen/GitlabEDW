with source AS (
    SELECT *
    FROM {{ source('netsuite_fivetran', 'transaction_lines') }}

), renamed AS (

    SELECT {{ dbt_utils.surrogate_key('transaction_id', 'transaction_line_id') }} AS transaction_lines_unique_id,
          -- keys
          transaction_id,
          transaction_line_id,
          account_id,
          department_id,
          subsidiary_id,

          -- info
          memo as memo,
          amount,
          gross_amount

    FROM source

)

SELECT *
FROM renamed

--CASE
--  WHEN account_name ILIKE '%Contract%'
--  THEN substring(md5(entity_name),16)
--  ELSE entity_name END AS entity_name,
--CASE
--  WHEN account_name ILIKE '%Contract%'
--  THEN substring(md5(memo),16)
--  ELSE memo END AS memo,
