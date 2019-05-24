{% set stage_list = dbt_utils.get_column_values(table=ref('ping_metrics_to_stage_mapping_data'), column='stage', max_records=1000) %}

WITH pings AS (
  SELECT
    change.*,
    bool.active_user_count AS user_count
  FROM analytics.pings_usage_data_monthly_change AS change
    LEFT JOIN analytics.pings_usage_data_boolean AS bool
      ON change.uuid = bool.uuid
      AND DATE_TRUNC('month', change.created_at) = DATE_TRUNC('month', bool.created_at)
)

SELECT
  DATE_TRUNC('month', pings.created_at)::DATE AS created_at,
  pings.ping_source,
  pings.main_edition,
  SUM(user_count)                             AS "Total",

  -- For each stage in stage_list, pass it to the `stage_mapping` macr
  {% for stage_name in stage_list %}
  {{stage_mapping( {{stage_name}}, ref('ping_metrics_to_stage_mapping_data'))}} 
  {% endfor %}
FROM pings
GROUP BY 1,2,3
ORDER BY 1