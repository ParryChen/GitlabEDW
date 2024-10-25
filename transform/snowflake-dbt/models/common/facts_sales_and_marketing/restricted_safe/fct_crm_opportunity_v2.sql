{{
  config(
    tags=['six_hourly']
  )
}}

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
     {{ dbt_utils.generate_surrogate_key(['source.opportunity_id', 'source.snapshot_date_id','order_type.dim_order_type_id']) }} AS fct_crm_opportunity_sk,
    -- grain defining keys: these should all be converted to surrogate keys and the natural keys left to the dimension tables.
    source.opportunity_id   AS dim_crm_opportunity_id,
    source.snapshot_date_id AS dim_snapshot_date_id,
    {{ get_keyed_nulls('order_type.dim_order_type_id') }} AS dim_order_type_id,
   
   -- degenerate dimensions
   --order_type.order_type_name, -- As part of a fct table this column should be excluded, but it was part of the initial spec.
    
    -- metrics
    source.net_arr
  FROM source
  LEFT JOIN order_type
    ON source.order_type_stamped = order_type.order_type_name
)

SELECT *
FROM fct
