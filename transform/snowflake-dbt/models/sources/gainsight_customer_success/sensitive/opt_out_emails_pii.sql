{{ config(
    tags=["mnpi","gainsight"],
      snowflake_warehouse="lab_transforming_xs"
) }}

WITH source AS (

  SELECT {{ nohash_sensitive_columns('opt_out_emails','email_address') }}
  FROM {{ref('opt_out_emails')}}

)

SELECT *
FROM source

