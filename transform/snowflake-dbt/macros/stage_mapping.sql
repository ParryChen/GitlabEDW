{% macro stage_mapping(stage, map_table) %}

     {%- call statement('get_mappings', fetch_result=True) %}

         SELECT stats_used_key_name
         FROM {{ map_table }} 
         where stage = '{{ stage }}'

     {%- endcall -%}

     {%- set value_list = load_result('get_mappings') -%}

     {%- if value_list and value_list['data'] -%}
         {%- set values = value_list['data'] | map(attribute=0) | list %}

     CASE WHEN
       {% for thing in values %} 
           pings.{{ thing }}_change > 0  -- Should pings table name also be a parameter?
          {%- if not loop.last %}
            OR
          {% else %}
             THEN
          {% endif %}
       {% endfor -%}      

     {%- else -%}
         {{ return(1) }} --might not need for list
     {%- endif -%}

     my_table.active_user_count END as {{ stage }}_sum

 {% endmacro %}
