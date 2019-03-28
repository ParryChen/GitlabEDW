-- depends_on: {{ ref('pings_usage_data') }}

{{
  config(
    materialized='incremental',
    unique_key='unique_key'
  )
}}

{%- call statement('stats_used', fetch_result=True) -%}
 SELECT DISTINCT f.key
 FROM {{ ref('pings_usage_data') }},
        lateral flatten(input => {{ ref('pings_usage_data') }}.stats_used) f
{%- endcall -%}


WITH usage_data as (

    SELECT * FROM {{ ref('pings_usage_data_unpacked') }}
    {% if is_incremental() %}
        WHERE created_at >= DATE_TRUNC('month', CURRENT_DATE) - interval '1 month'
    {% endif %}

), usage_data_month_base as (

    SELECT  md5(usage_data.uuid || date_trunc('month', usage_data.created_at)::date)                         AS unique_key,
            md5(usage_data.uuid || (date_trunc('month', usage_data.created_at) + INTERVAL '1 month') ::date) AS next_unique_key,
            uuid                                                                                             AS uuid,

            {%- for row in load_result('stats_used')['data'] -%}
            max({{row[0]}})                                                                                  AS {{row[0]}},
            {%- endfor -%}

            DATE_TRUNC('month', created_at)                                                                  AS created_at

    FROM usage_data
    GROUP BY 1, 2, 3, 4
)

SELECT  this_month.*,
        CASE WHEN next_month.next_unique_key IS NOT NULL
                THEN FALSE
             ELSE TRUE
        END AS churned_next_month,
        CASE WHEN this_month.uuid = 'ea8bf810-1d6f-4a6a-b4fd-93e8cbd8b57f'
                THEN 'SaaS'
             ELSE 'Self-Hosted'
        END AS ping_source
FROM usage_data_month_base this_month
LEFT JOIN usage_data_month_base next_month
  ON this_month.next_unique_key = next_month.unique_key
