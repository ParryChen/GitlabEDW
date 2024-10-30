{# 
This will override the snowflake adapter test materialization 
so that the set and unset of the warehouse can be added.  
#}

{%- materialization test, adapter='snowflake' -%}

    {% set original_query_tag = set_query_tag() %}
    {% set original_warehouse = set_warehouse() %}
    {% set relations = materialization_test_default() %}
    {% do unset_warehouse(original_warehouse) %}
    {% do unset_query_tag(original_query_tag) %}
    {{ return(relations) }}

{%- endmaterialization -%}