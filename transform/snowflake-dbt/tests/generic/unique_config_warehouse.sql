{% test unique_config_warehouse(model, column_name, warehouse_name='DBT_XS_WH') %}

{% set default_warehouse = target.warehouse %}

{# set_warehouse(warehouse_name) #}

{# set original_warehouse = snowflake__set_warehouse()#}

{% set macro = adapter.dispatch('test_unique', 'dbt') %}
{# call statement('main', language='sql') #}
/*
{% set new_warehouse = config.get('meta') %}
{{ new_warehouse }}
*/
  {{ macro(model, column_name) }}
{# endcall #}

{# set_warehouse(default_warehouse) #}

{% endtest %}
