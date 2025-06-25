-- models/testing/downstream_renamed_model.sql
{{ config(
    materialized = 'table',
    post_hook = ["{{ mask_model() }}"]
) }}

SELECT 
  email AS user_email, 
  full_name,
  created_at
FROM {{ ref('upstream_test_model') }}