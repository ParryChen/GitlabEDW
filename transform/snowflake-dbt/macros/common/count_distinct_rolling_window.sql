{%- macro count_distinct_rolling_window(source_table, distinct_column, other_columns_list, date_column_name='ping_date', window_in_days=28) -%}

{% set source_table_name = source_table %}%}
{% set time_window = window_in_days - 1 %}
{% set date_column = date_column_name %}
{% set distinct_column = distinct_column %}

WITH base AS (
  SELECT {{ date_column }}     AS ping_date,
         {% for other_column in other_columns_list %}
            {{ other_column }} AS {{ other_column }},
         {%- endfor -%}
         {{ distinct_column }} AS {{ distinct_column }}
    FROM {{ ref(source_table_name) }}
   WHERE metrics_path = 'redis_hll_counters.ide_edit.g_edit_by_sfe_monthly'
), min_max AS (
  SELECT MIN(ping_date) AS min_date,
         MAX(ping_date) AS max_date
    FROM base
), generate_rolling_window AS (
  SELECT ping_date,
         metrics_path,
         ultimate_parent_namespace_id,
         {{ distinct_column }},
         generate_list(DATEADD(day, -{{ time_window }},  ping_date), ping_date) AS rolling_window
    FROM base
)
SELECT DATEADD(day, {{ time_window }}, unnest_dates.value::DATE) AS ddate,
       generate_rolling_window.metrics_path,
       generate_rolling_window.ultimate_parent_namespace_id,
       COUNT(DISTINCT generate_rolling_window.{{ distinct_column }}) AS distinct_user_count
  FROM generate_rolling_window,
       LATERAL FLATTEN(INPUT => generate_rolling_window.rolling_window) AS unnest_dates
 WHERE ddate BETWEEN (SELECT DATEADD(day, -{{ time_window }}, min_date) FROM min_max) AND (SELECT max_date FROM min_max)
 GROUP BY ALL

{%- endmacro -%}