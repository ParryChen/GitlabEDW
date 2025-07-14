{{ config(
    tags=["product", "mnpi_exception"],
    snowflake_warehouse=generate_warehouse_name('XL')
) }}

{{ simple_cte([
    ('map_namespace_subscription_product', 'map_namespace_subscription_product'),
    ('map_installation_subscription_product', 'map_installation_subscription_product'),
    ('dim_product_detail', 'dim_product_detail'),
    ('prep_date', 'prep_date')
]) }}

/*
This model creates a unified view of add-on subscriptions across both namespace (GitLab.com)
and installation (Self-Managed/Dedicated) product entities. It serves as the single source of truth
for add-on subscription data to be used across Service Ping, Snowplow, and GitLab.com data sources.

The model combines data from existing mapping tables and enriches it with product detail information
to identify add-on products and present them in a standardized format.

Potential Add-On Types (configurable via seed data):
- GitLab Duo Pro
- GitLab Duo Enterprise  
- GitLab Duo Core
- GitLab Duo with Amazon Q
- Enterprise Agile Planning
- Compute Minutes
- Storage
- GitLab Duo Pro Trial
- GitLab Duo Enterprise Trial
*/

, namespace_add_ons AS (
  SELECT 
    map_namespace_subscription_product.date_actual,
    'namespace' AS product_entity_type,
    map_namespace_subscription_product.dim_namespace_id AS product_entity_id,
    NULL AS dim_installation_id,
    map_namespace_subscription_product.dim_namespace_id,
    map_namespace_subscription_product.dim_subscription_id,
    map_namespace_subscription_product.dim_subscription_id_original,
    map_namespace_subscription_product.dim_crm_account_id,
    map_namespace_subscription_product.subscription_version,
    map_namespace_subscription_product.dim_product_detail_id,
    map_namespace_subscription_product.charge_type,
    map_namespace_subscription_product.is_positive_mrr,
    dim_product_detail.product_category,
    dim_product_detail.product_rate_plan_name,
    dim_product_detail.product_rate_plan_category,
    -- Standardize add-on product names
    CASE
      WHEN dim_product_detail.product_rate_plan_name ILIKE '%duo pro%' 
        AND dim_product_detail.product_rate_plan_name NOT ILIKE '%trial%'
        THEN 'GitLab Duo Pro'
      WHEN dim_product_detail.product_rate_plan_name ILIKE '%duo enterprise%' 
        AND dim_product_detail.product_rate_plan_name NOT ILIKE '%trial%'
        THEN 'GitLab Duo Enterprise'
      WHEN dim_product_detail.product_rate_plan_name ILIKE '%duo core%'
        THEN 'GitLab Duo Core'
      WHEN dim_product_detail.product_rate_plan_name ILIKE '%duo%amazon%q%'
        THEN 'GitLab Duo with Amazon Q'
      WHEN dim_product_detail.product_rate_plan_name ILIKE '%enterprise agile planning%'
        THEN 'Enterprise Agile Planning'
      WHEN dim_product_detail.product_rate_plan_name ILIKE '%compute%minute%'
        THEN 'Compute Minutes'
      WHEN dim_product_detail.product_rate_plan_name ILIKE '%storage%'
        AND dim_product_detail.product_category = 'Add On Services'
        THEN 'Storage'
      WHEN dim_product_detail.product_rate_plan_name ILIKE '%duo pro%trial%'
        THEN 'GitLab Duo Pro Trial'
      WHEN dim_product_detail.product_rate_plan_name ILIKE '%duo enterprise%trial%'
        THEN 'GitLab Duo Enterprise Trial'
      ELSE TRIM(SPLIT_PART(SPLIT_PART(dim_product_detail.product_rate_plan_category, '(', 1), '- ', 2))
    END AS add_on_product_name_standardized
  FROM map_namespace_subscription_product
  LEFT JOIN dim_product_detail
    ON map_namespace_subscription_product.dim_product_detail_id = dim_product_detail.dim_product_detail_id
  WHERE dim_product_detail.product_category = 'Add On Services'
    OR dim_product_detail.product_rate_plan_name ILIKE '%duo%'
    OR SPLIT_PART(dim_product_detail.product_rate_plan_category, ' - ', 2) = 'GitLab Duo with Amazon Q'
),

installation_add_ons AS (
  SELECT 
    map_installation_subscription_product.date_actual,
    'installation' AS product_entity_type,
    map_installation_subscription_product.dim_installation_id AS product_entity_id,
    map_installation_subscription_product.dim_installation_id,
    NULL AS dim_namespace_id,
    map_installation_subscription_product.dim_subscription_id,
    map_installation_subscription_product.dim_subscription_id_original,
    map_installation_subscription_product.dim_crm_account_id,
    map_installation_subscription_product.subscription_version,
    map_installation_subscription_product.dim_product_detail_id,
    map_installation_subscription_product.charge_type,
    map_installation_subscription_product.is_positive_mrr,
    dim_product_detail.product_category,
    dim_product_detail.product_rate_plan_name,
    dim_product_detail.product_rate_plan_category,
    -- Standardize add-on product names (same logic as namespace)
    CASE
      WHEN dim_product_detail.product_rate_plan_name ILIKE '%duo pro%' 
        AND dim_product_detail.product_rate_plan_name NOT ILIKE '%trial%'
        THEN 'GitLab Duo Pro'
      WHEN dim_product_detail.product_rate_plan_name ILIKE '%duo enterprise%' 
        AND dim_product_detail.product_rate_plan_name NOT ILIKE '%trial%'
        THEN 'GitLab Duo Enterprise'
      WHEN dim_product_detail.product_rate_plan_name ILIKE '%duo core%'
        THEN 'GitLab Duo Core'
      WHEN dim_product_detail.product_rate_plan_name ILIKE '%duo%amazon%q%'
        THEN 'GitLab Duo with Amazon Q'
      WHEN dim_product_detail.product_rate_plan_name ILIKE '%enterprise agile planning%'
        THEN 'Enterprise Agile Planning'
      WHEN dim_product_detail.product_rate_plan_name ILIKE '%compute%minute%'
        THEN 'Compute Minutes'
      WHEN dim_product_detail.product_rate_plan_name ILIKE '%storage%'
        AND dim_product_detail.product_category = 'Add On Services'
        THEN 'Storage'
      WHEN dim_product_detail.product_rate_plan_name ILIKE '%duo pro%trial%'
        THEN 'GitLab Duo Pro Trial'
      WHEN dim_product_detail.product_rate_plan_name ILIKE '%duo enterprise%trial%'
        THEN 'GitLab Duo Enterprise Trial'
      ELSE TRIM(SPLIT_PART(SPLIT_PART(dim_product_detail.product_rate_plan_category, '(', 1), '- ', 2))
    END AS add_on_product_name_standardized
  FROM map_installation_subscription_product
  LEFT JOIN dim_product_detail
    ON map_installation_subscription_product.dim_product_detail_id = dim_product_detail.dim_product_detail_id
  WHERE dim_product_detail.product_category = 'Add On Services'
    OR dim_product_detail.product_rate_plan_name ILIKE '%duo%'
    OR SPLIT_PART(dim_product_detail.product_rate_plan_category, ' - ', 2) = 'GitLab Duo with Amazon Q'
),

combined_add_ons AS (
  SELECT * FROM namespace_add_ons
  UNION ALL
  SELECT * FROM installation_add_ons
)

SELECT DISTINCT
  combined_add_ons.date_actual,
  combined_add_ons.product_entity_type,
  combined_add_ons.product_entity_id,
  combined_add_ons.dim_installation_id,
  combined_add_ons.dim_namespace_id,
  combined_add_ons.dim_subscription_id,
  combined_add_ons.dim_subscription_id_original,
  combined_add_ons.dim_crm_account_id,
  combined_add_ons.subscription_version,
  combined_add_ons.dim_product_detail_id,
  combined_add_ons.charge_type,
  combined_add_ons.is_positive_mrr,
  combined_add_ons.product_category,
  combined_add_ons.product_rate_plan_name,
  combined_add_ons.product_rate_plan_category,
  combined_add_ons.add_on_product_name_standardized,
  -- Aggregate all add-ons for the product entity on a given date
  ARRAY_TO_STRING(
    ARRAY_UNIQUE_AGG(combined_add_ons.add_on_product_name_standardized) 
    WITHIN GROUP (ORDER BY combined_add_ons.add_on_product_name_standardized),
    ', '
  ) OVER (
    PARTITION BY 
      combined_add_ons.date_actual,
      combined_add_ons.product_entity_type,
      combined_add_ons.product_entity_id
  ) AS add_ons_at_event_date,
  {{ dbt_utils.generate_surrogate_key([
      'combined_add_ons.date_actual',
      'combined_add_ons.product_entity_type', 
      'combined_add_ons.product_entity_id',
      'combined_add_ons.dim_subscription_id',
      'combined_add_ons.dim_product_detail_id'
    ])
  }} AS primary_key,
  prep_date.is_current_date
FROM combined_add_ons
LEFT JOIN prep_date
  ON combined_add_ons.date_actual = prep_date.date_actual
WHERE combined_add_ons.add_on_product_name_standardized IS NOT NULL
  AND combined_add_ons.charge_type = 'Recurring'