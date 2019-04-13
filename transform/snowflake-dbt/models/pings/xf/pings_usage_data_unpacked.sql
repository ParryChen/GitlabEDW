-- depends_on: {{ ref('pings_usage_data') }}
{{
  config(
    materialized='incremental',
    unique_key='unique_id', 
    schema='analytics'
  )
}}

{{get_pings_json_keys()}}

WITH usage_data AS (

    SELECT * FROM {{ ref('pings_usage_data') }}
    {% if is_incremental() %}
    WHERE created_at > (SELECT dateadd(day, -8, max(created_at)::date) from {{this}} -- for late arriving pings
    {% endif %}

), unpacked AS (

SELECT  id,
        {{ dbt_utils.surrogate_key('license_id', 'uuid', 'hostname') }}               AS instance_id,
        version                                                                       AS version,
        installation_type                                                             AS installation_type,
        active_user_count                                                             AS active_user_count,
        created_at::date                                                              AS ping_date,
        mattermost_enabled                                                            AS is_mattermost_enabled,
        edition                                                                       AS edition,
        concat(concat(SPLIT_PART(version, '.', 1), '.'), SPLIT_PART(version, '.', 2)) AS major_version,
        CASE WHEN version LIKE '%ee%' THEN 'EE' 
          ELSE 'CE' END                                                               AS main_edition,
        CASE WHEN edition LIKE '%CE%' THEN 'Core'
            WHEN edition LIKE '%EES%' THEN 'Starter'
            WHEN edition LIKE '%EEP%' THEN 'Premium'
            WHEN edition LIKE '%EEU%' THEN 'Ultimate'
            WHEN edition LIKE '%EE Free%' THEN 'Core'
            WHEN edition LIKE '%EE%' THEN 'Starter'
          ELSE null END                                                               AS edition_type,
        CASE WHEN uuid = 'ea8bf810-1d6f-4a6a-b4fd-93e8cbd8b57f' THEN 'SaaS'
          ELSE 'Self-Hosted' END                                                      AS ping_source,
        {%- for row in load_result('stats_used')['data'] -%}
        stats_used:{{row[0]}}::numeric                                                AS {{row[1]}} {{"," if not loop.last}}
        {%- endfor -%}
FROM usage_data

), deduped AS (

  SELECT  {{ dbt_utils.surrogate_key('ping_date', 'instance_id') }} as unique_id,

      ping_date,
      instance_id,

      --info 
      ping_source,
      listagg(distinct installation_type, ',') as installation_type,
      

      -- metrics
      max(version) as version,
      max(major_version) as major_version,
      max(is_mattermost_enabled) as is_mattermost_enabled,
      max(active_user_count) as active_user_count,
      max(edition) as latest_edition,
      max(main_edition) as main_edition,
      max(edition_type) as edition_type, 
      {%- for row in load_result('stats_used')['data'] -%}
      max({{row[1]}}) as {{row[1]}} {{"," if not loop.last}}
      {%- endfor -%}

  FROM unpacked
  {{ dbt_utils.group_by(n=4) }}
)

SELECT *
FROM deduped

-- churn needs to be moved to periscope just using lag based on uuid
-- usage data month is now useless
-- change
-- CASE WHEN feature_usage - lag(feature_usage) OVER (PARTITION BY uuid ORDER BY created_at) >= 0
--      THEN feature_usage - lag(feature_usage) OVER (PARTITION BY uuid ORDER BY created_at)
--      ELSE feature_usage
--    END AS feature_usage_change
