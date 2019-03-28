-- depends_on: {{ ref('pings_usage_data') }}

{%- call statement('stats_used', fetch_result=True) -%}
 SELECT DISTINCT f.key
 FROM {{ ref('pings_usage_data') }},
        lateral flatten(input => {{ ref('pings_usage_data') }}.stats_used) f
{%- endcall -%}

WITH usage_month as (

    SELECT * FROM {{ ref('pings_usage_data_month') }}

)

SELECT  DISTINCT *,
        {%- for row in load_result('stats_used')['data'] -%}
        {{ case_when_boolean_int("row[0]") }}                                       AS {{row[0]}}_active,
        {%- endfor -%}
        *
FROM usage_month