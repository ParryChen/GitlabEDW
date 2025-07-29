{{ config(materialized = 'table') }}

SELECT 
  email AS user_email,
  full_name
FROM {{ ref('upstream_masked_test') }}