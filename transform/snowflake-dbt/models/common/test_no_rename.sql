-- models/testing/downstream_test_model.sql
{{ config(
    materialized = 'table',
    post_hook = ["{{ mask_model() }}"]
) }}

SELECT 
  email,       
  full_name,
  created_at
FROM {{ ref('upstream_test_model') }}