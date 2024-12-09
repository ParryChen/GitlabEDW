{{ config(
    tags=["product", "mnpi_exception"],
    materialized = "incremental",
    unique_key = "ping_instance_metric_id",
    on_schema_change="sync_all_columns",
    incremental_strategy="delete+insert",
    tmp_relation_type="table"
) }}

-- Check insert Only +incremental_strategy: append, delete+insert. Cant do append as some of the records in the preceding tables are doing updates.
-- Check table vs view on interna incremantl talbe +tmp_relation_type: table | view

WITH final AS (
    
    SELECT 
      {{ dbt_utils.star(from=ref('mart_ping_instance_metric_7_day'), except=['CREATED_BY', 'UPDATED_BY', 'MODEL_CREATED_DATE', 
        'MODEL_UPDATED_DATE', 'DBT_CREATED_AT', 'DBT_UPDATED_AT']) }}
    FROM {{ ref('mart_ping_instance_metric_7_day') }}
    {% if is_incremental() -%} 
    WHERE dimensions_checked_at > (SELECT MAX(dimensions_checked_at) FROM {{ this }} WHERE time_frame = '7d')
    {%- endif %}
    
    UNION ALL
    
    SELECT 
      {{ dbt_utils.star(from=ref('mart_ping_instance_metric_28_day'), except=['CREATED_BY', 'UPDATED_BY', 'MODEL_CREATED_DATE', 
        'MODEL_UPDATED_DATE', 'DBT_CREATED_AT', 'DBT_UPDATED_AT']) }}
    FROM {{ ref('mart_ping_instance_metric_28_day') }}
    {% if is_incremental() -%} 
    WHERE dimensions_checked_at > (SELECT MAX(dimensions_checked_at) FROM {{ this }} WHERE time_frame = '28d')
    {%- endif %} 
    
    UNION ALL
    
    SELECT 
      {{ dbt_utils.star(from=ref('mart_ping_instance_metric_all_time'), except=['CREATED_BY', 'UPDATED_BY', 'MODEL_CREATED_DATE', 
        'MODEL_UPDATED_DATE', 'DBT_CREATED_AT', 'DBT_UPDATED_AT']) }}
    FROM {{ ref('mart_ping_instance_metric_all_time') }} 
    {% if is_incremental() -%} 
    WHERE dimensions_checked_at > (SELECT MAX(dimensions_checked_at) FROM {{ this }} WHERE time_frame = 'all')
    {%- endif %}
    
)

{{ dbt_audit(
    cte_ref="final",
    created_by="@icooper-acp",
    updated_by="@pempey",
    created_date="2022-05-03",
    updated_date="2024-12-04"
) }}

