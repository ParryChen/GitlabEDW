WITH usage_month AS (

    SELECT * FROM {{ ref('pings_usage_data_month') }}

)

{{get_pings_json_keys()}}
{%- set stats = load_result('stats_used') -%}
{%- set json_keys = stats['data'] -%}

SELECT
     DISTINCT
      {%- for row in json_keys -%}
      {{ case_when_boolean_int("row[0]") }}                                       AS {{row[0]}}_active,
      {%- endfor -%}
      *
FROM usage_month