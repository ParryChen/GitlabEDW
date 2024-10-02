{{ config(
    snowflake_warehouse="lab_transforming_xs"
) }}

WITH source AS (

  SELECT * 
  FROM {{ source('driveload', 'invoice_aging_detail') }}

), renamed AS (

    SELECT
      *
    FROM source

)

SELECT * 
FROM renamed