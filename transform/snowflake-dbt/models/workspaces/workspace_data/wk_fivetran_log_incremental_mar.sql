{{ config(alias='wk_fivetran_log_incremental_mar') }}

WITH source AS (
  SELECT *
  FROM {{ ref('fivetran_log_incremental_mar_source') }}
)

SELECT * FROM source