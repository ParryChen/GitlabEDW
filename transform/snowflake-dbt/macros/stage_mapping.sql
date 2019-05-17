 {% macro stage_mapping(stage, map_table) %}

     {%- call statement('get_mappings', fetch_result=True) %}

         select stats_used_key_name
         from {{ map_table }} 
         where stage = {{ stage }}

     {%- endcall -%}

     {%- set value_list = load_result('get_mappings') -%}

     {%- if value_list and value_list['data'] -%}
         {%- set values = value_list['data'] | map(attribute=0) | list %}

     {% for thing in values %}
      CASE WHEN {{ thing }}_change

     {%- else -%}
         {{ return(1) }}
     {% endfor %}
 {%- endif -%}

 {% endmacro %}
