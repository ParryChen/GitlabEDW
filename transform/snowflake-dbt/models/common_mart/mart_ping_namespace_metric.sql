{{ config(
    tags=["product", "mnpi_exception"],
    materialized = "incremental",
    unique_key = "ping_namespace_metric_pk",
    snowflake_warehouse=generate_warehouse_name('XL'),
    on_schema_change = "sync_all_columns"
) }}

{{ simple_cte([
    ('dim_ping_metric', 'dim_ping_metric'),
    ('dim_date', 'dim_date'),
    ('dim_namespace', 'dim_namespace')
    ])

}},

fct_ping_namespace_metric AS (

  SELECT
    *
  FROM {{ ref('fct_ping_namespace_metric') }}
  {% if is_incremental() %}
  WHERE ping_created_at >= (SELECT MAX(ping_created_at) FROM {{this}})
  {% endif %}

)

SELECT

  -- Primary Key
  fct_ping_namespace_metric.ping_namespace_metric_pk,

  -- Foreign Keys
  fct_ping_namespace_metric.dim_namespace_id,

  -- Ping data
  fct_ping_namespace_metric.ping_created_at,
  dim_date.first_day_of_month                         AS ping_created_date_month,
  fct_ping_namespace_metric.metrics_path,
  fct_ping_namespace_metric.metric_value,
  FALSE AS has_timed_out,

  -- Date flags
  IFF(ROW_NUMBER() OVER (
    PARTITION BY 
      fct_ping_namespace_metric.dim_namespace_id,
      fct_ping_namespace_metric.metrics_path,
      dim_date.first_day_of_month
    ORDER BY 
      fct_ping_namespace_metric.ping_created_at DESC
    ) = 1, TRUE, FALSE
  ) AS last_ping_of_month_flag,
  IFF(ROW_NUMBER() OVER (
    PARTITION BY 
      fct_ping_namespace_metric.dim_namespace_id,
      fct_ping_namespace_metric.metrics_path, 
      dim_date.first_day_of_week
    ORDER BY 
      fct_ping_namespace_metric.ping_created_at DESC
    ) = 1, TRUE, FALSE
  ) AS last_ping_of_week_flag,

  -- Metric data
  dim_ping_metric.section_name,
  dim_ping_metric.stage_name,
  dim_ping_metric.group_name,
  dim_ping_metric.time_frame,
  dim_ping_metric.is_smau,
  dim_ping_metric.is_gmau,
  dim_ping_metric.is_paid_gmau,
  dim_ping_metric.is_umau,
  dim_ping_metric.is_health_score_metric,
  dim_ping_metric.is_lighthouse_metric,
  dim_ping_metric.is_leading_indicator_metric,

  -- Namespace data
  dim_namespace.namespace_is_internal
FROM fct_ping_namespace_metric
JOIN dim_ping_metric
  ON fct_ping_namespace_metric.ping_metric_id = dim_ping_metric.ping_metric_id
JOIN dim_date
  ON dim_date.date_id = fct_ping_namespace_metric.dim_ping_date_id
JOIN dim_namespace
  ON dim_namespace.dim_namespace_id::VARCHAR = fct_ping_namespace_metric.dim_namespace_id
