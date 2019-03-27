{%- macro get_pings_json_keys() -%}

{%- call statement('stats_used', fetch_result=True) -%}
 SELECT DISTINCT f.key
 FROM {{ ref('pings_usage_data') }},
        lateral flatten(input => {{ ref('pings_usage_data') }}.stats_used) f
{%- endcall -%}

{%- endmacro -%}