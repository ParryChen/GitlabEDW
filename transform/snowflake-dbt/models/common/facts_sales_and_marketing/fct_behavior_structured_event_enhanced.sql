{{ config(
  materialized='incremental',
  incremental_strategy='delete+insert',
  unique_key='behavior_structured_event_pk',
  tags=['product'],
  full_refresh= only_force_full_refresh(),
  on_schema_change='sync_all_columns',
  cluster_by=['behavior_at::DATE','event_action'],
  automatic_clustering='true',
  snowflake_warehouse=generate_warehouse_name('XL')
)

}}

WITH structured_behavior AS (

  SELECT *
  FROM {{ ref('fct_behavior_structured_event') }}

),

behavior_event AS (

  SELECT *
  FROM {{ ref('dim_behavior_event') }}

),

unit_primitives AS (

  SELECT *
  FROM {{ ref('dim_ai_gateway_unit_primitives') }}

)

SELECT 
  structured_behavior.* EXCLUDE(dim_behavior_event_sk, event_label, clean_event_label, created_by, updated_by, model_created_date, model_updated_date, dbt_created_at, dbt_updated_at, feature_category),
  behavior_event.* EXCLUDE(created_by, updated_by, model_created_date, model_updated_date, dbt_created_at, dbt_updated_at), 
  unit_primitives.*
FROM structured_behavior
LEFT JOIN behavior_event
  ON structured_behavior.dim_behavior_event_sk = behavior_event.dim_behavior_event_sk
LEFT JOIN unit_primitives
  ON behavior_event.unit_primitive = unit_primitives.unit_primitive_name
{% if is_incremental() %}

    AND behavior_at > (SELECT MAX({{ var('incremental_backfill_date', 'behavior_at') }}) FROM {{ this }})
    AND behavior_at <= (SELECT DATEADD(MONTH, 1, MAX({{ var('incremental_backfill_date', 'behavior_at') }})) FROM {{ this }})

{% else %}
-- This will cover the first creation of the table or a full refresh and requires that the table be backfilled
WHERE behavior_at > DATEADD('day', -30 ,CURRENT_DATE())

{% endif %}