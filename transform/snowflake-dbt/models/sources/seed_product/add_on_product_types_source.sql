{{ config(
    tags=["product"]
) }}

SELECT
  add_on_product_name,
  add_on_category,
  is_trial,
  is_active,
  description,
  product_rate_plan_pattern
FROM {{ ref('add_on_product_types') }}
WHERE is_active = TRUE