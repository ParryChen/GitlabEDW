{% macro generate_add_ons_at_event_timestamp(
    date_column,
    product_entity_type,
    product_entity_id_column,
    time_grain='date'
) %}

/*
This macro generates standardized add_ons_at_event_timestamp columns that can be used
across Service Ping, Snowplow, and GitLab.com data sources.

Parameters:
- date_column: The date column from the source table (e.g., 'behavior_at::DATE', 'ping_created_at::DATE')
- product_entity_type: Either 'namespace' or 'installation' 
- product_entity_id_column: The column containing the product entity ID
- time_grain: 'date', 'week', or 'month' for different aggregation levels

Returns:
- A standardized string containing comma-separated add-on names active at the event timestamp

Usage examples:
{{ generate_add_ons_at_event_timestamp('behavior_at::DATE', 'namespace', 'dim_namespace_id') }}
{{ generate_add_ons_at_event_timestamp('ping_created_at::DATE', 'installation', 'dim_installation_id', 'month') }}
*/

{%- set date_trunc_function -%}
  {%- if time_grain == 'week' -%}
    DATE_TRUNC('WEEK', {{ date_column }})
  {%- elif time_grain == 'month' -%}
    DATE_TRUNC('MONTH', {{ date_column }})
  {%- else -%}
    {{ date_column }}
  {%- endif -%}
{%- endset -%}

(
  SELECT ARRAY_TO_STRING(
    ARRAY_UNIQUE_AGG(map_add_on_subscription_product.add_on_product_name_standardized)
    WITHIN GROUP (ORDER BY map_add_on_subscription_product.add_on_product_name_standardized),
    ', '
  )
  FROM {{ ref('map_add_on_subscription_product') }} AS map_add_on_subscription_product
  WHERE map_add_on_subscription_product.product_entity_type = '{{ product_entity_type }}'
    AND map_add_on_subscription_product.product_entity_id = {{ product_entity_id_column }}
    AND {{ date_trunc_function }} = map_add_on_subscription_product.date_actual
    AND map_add_on_subscription_product.is_positive_mrr = TRUE
)

{% endmacro %}