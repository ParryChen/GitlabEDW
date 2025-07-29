{{ config(materialized = 'table') }}

SELECT 
  'test@example.com' AS email,
  'John Doe' AS full_name