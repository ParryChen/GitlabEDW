-- models/testing/upstream_test_model.sql
{{ config(
    materialized = 'table',
    post_hook = ["{{ mask_model() }}"]
) }}

SELECT 
  'test@example.com' AS email,
  'John Doe' AS full_name,
  CURRENT_TIMESTAMP() AS created_at