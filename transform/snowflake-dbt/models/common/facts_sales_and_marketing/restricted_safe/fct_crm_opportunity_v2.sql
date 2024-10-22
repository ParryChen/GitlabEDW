WITH source AS (
  SELECT *
  FROM {{ ref('prep_opportunity_derived') }}
  WHERE is_current = TRUE
),

order_type AS (
  SELECT *
  FROM {{ ref('prep_order_type') }}
),

fct AS (
  SELECT 
    source.opportunity_id AS dim_crm_opportunity_id,
    source.snapshot_date_id AS dim_snapshot_date_id,
    order_type.dim_order_type_id,
    order_type.order_type_name,
    source.net_arr
  FROM source 
  LEFT JOIN order_type
      ON source.order_type_stamped = order_type.order_type_name
)

SELECT *
FROM fct
