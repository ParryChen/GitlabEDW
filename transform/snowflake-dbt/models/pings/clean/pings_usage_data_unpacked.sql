{{
  config(
    materialized='incremental',
    unique_key='id', 
    schema='analytics'
  )
}}


{%- call statement('stats_used', fetch_result=True) -%}
    SELECT DISTINCT f.key
      FROM {{ ref('pings_usage_data') }},
        lateral flatten(input => pings_usage_data.stats_used) f
{%- endcall -%}

{%- set stats = load_result('stats_used') -%}
{%- set stats_data = stats['data'] -%}
{%- set data_labels = [] -%}
{%- for row in stats_data -%}
    {{ data_labels.append(row[0]) }}
{% endfor %}


WITH usage_data AS (
    SELECT * FROM {{ ref('pings_usage_data') }}
)

SELECT
  id,
  source_ip,
  version,
  installation_type,
  active_user_count,
  created_at,
  mattermost_enabled,
  uuid,
  edition,
  CASE
    WHEN version LIKE '%ee%'
      THEN 'EE'
    ELSE 'CE' END                                                   AS main_edition,
  CASE
--     Comes from https://gitlab.com/gitlab-org/gitlab-ee/blob/2dae25c3b780205f072833cd290e481dae436f3b/lib/gitlab/usage_data.rb#L154
    WHEN edition LIKE '%CE%'
      THEN 'Core'
    WHEN edition LIKE '%EES%'
      THEN 'Starter'
    WHEN edition LIKE '%EEP%'
      THEN 'Premium'
    WHEN edition LIKE '%EEU%'
      THEN 'Ultimate'
    WHEN edition LIKE '%EE Free%'
      THEN 'Core'
    WHEN edition LIKE '%EE%'
      THEN 'Starter'
    ELSE null END             AS edition_type,
  hostname,
  host_id,
  {%- for field in data_labels -%}
  (stats_used[{{field}}]::numeric)                            AS {{field}},
  {%- endfor -%}
  concat(concat(SPLIT_PART(version, '.', 1), '.'), SPLIT_PART(version, '.', 2)) AS major_version
FROM usage_data
{% if is_incremental() %}
    WHERE created_at > (SELECT max(created_at) FROM {{ this }})
{% endif %}
