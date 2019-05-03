{{ config({
    "schema": "analytics",
    "post-hook": "grant select on {{this}} to role reporter"
    })
}}

{% set ping_list = dbt_utils.get_column_values(table=ref('pings_list'), column='full_ping_name', max_records=1000) %}

WITH usage_month as (

    SELECT * FROM {{ ref('pings_usage_data_month') }}

)

SELECT  DISTINCT *,

        CASE WHEN uuid = 'ea8bf810-1d6f-4a6a-b4fd-93e8cbd8b57f'
                THEN 'SaaS'
             ELSE 'Self-Hosted'
        END AS ping_source,

        {% for ping_name in ping_list %}
        {{ case_when_boolean_int( ping_name ) }}                                       AS {{ping_name}}_active {{ "," if not loop.last }}
        {% endfor %} 
   
FROM usage_month