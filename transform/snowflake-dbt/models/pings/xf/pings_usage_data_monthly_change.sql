  -- depends_on: {{ ref('pings_usage_data') }}
{{
  config(
    materialized='incremental',
    unique_key='unique_key',
    schema='analytics'
  )
}}

{%- call statement('stats_used', fetch_result=True) -%}
 SELECT DISTINCT f.key
 FROM {{ ref('pings_usage_data') }},
        lateral flatten(input => {{ ref('pings_usage_data') }}.stats_used) f
{%- endcall -%}

WITH pings_mom_change as (

  SELECT  md5(uuid || created_at)             AS unique_key,
          uuid                                AS uuid,
          edition                             AS edition,
          main_edition                        AS main_edition,
          edition_type                        AS edition_type,

          {%- for row in load_result('stats_used')['data'] -%}
          {{ monthly_change(row[0]) }},
          {%- endfor -%}

          created_at                          AS created_at
  FROM {{ ref("pings_usage_data_month") }}
  {% if is_incremental() %}
      WHERE created_at >= DATE_TRUNC('month', CURRENT_DATE) - interval '1 month'
  {% endif %}

)

SELECT * FROM pings_mom_change
