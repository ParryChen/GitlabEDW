
{# Original macro #}
{% macro _set_warehouse(warehouse_name='DBT_XS_WH') %}

{% if execute %}
   {% set warehouse_query %}
       USE WAREHOUSE {{ warehouse_name }};
   {% endset %}

   {% do run_query(warehouse_query) %}
{% endif %}

{%- endmacro -%}


{# 
Even though there is not a macro called this in core, seeing up this way
so that it reads better in the materialization.
#}
{% macro set_warehouse() -%}
    {{ return(adapter.dispatch('set_warehouse', 'dbt')()) }}
{% endmacro %}

{#
This macro will read the meta config for a warehouse name or a warehouse size,
passing the original warehouse back so that it can be reset upon completion.

The `generate_warehouse_name` macro is currently what we use at gitlab to set the 
warehouse based on a size as we use different warehouses in Development and Production.
#}

{% macro snowflake__set_warehouse() -%}
  {% set new_warehouse_size = config.get('meta')['warehouse_size'] %}
  {% if new_warehouse_size %}
    {% set new_warehouse = generate_warehouse_name(new_warehouse_size) %}
  {% else %}
    {% set new_warehouse = config.get('meta')['warehouse_name'] %}
  {% endif %}
  {% if new_warehouse %}
    {% set original_warehouse = target.warehouse %}
    {{ log("Setting warehouse to '" ~ new_warehouse ~ "'. Will reset to '" ~ original_warehouse ~ "' after materialization.") }}
    {% do run_query("use warehouse {}".format(new_warehouse)) %}
    {{ return(original_warehouse)}}
  {% endif %}
  {{ return(none)}}
{% endmacro %}

{% macro unset_warehouse(original_warehouse) -%}
    {{ return(adapter.dispatch('unset_warehouse', 'dbt')(original_warehouse)) }}
{% endmacro %}

{#
If any custom warehouse, name or size, has been set this macro will 
set the warehouse to the passed 'original' warehouse

The `generate_warehouse_name` macro is currently what we use at gitlab to set the 
warehouse based on a size as we use different warehouses in Development and Production.
#}


{% macro snowflake__unset_warehouse(original_warehouse) -%}
  {% set new_warehouse_size = config.get('meta')['warehouse_size'] %}
  {% if new_warehouse_size %}
    {% set new_warehouse = generate_warehouse_name(new_warehouse_size) %}
  {% else %}
    {% set new_warehouse = config.get('meta')['warehouse_name'] %}
  {% endif %}
  {% if new_warehouse %}
    {% if original_warehouse %}
      {{ log("Resetting warehouse to '" ~ original_warehouse ~ "'.") }}
      {% do run_query("use warehouse {}".format(original_warehouse)) %}
    {% else %}
      {{ log("Original warehouse is not defined. Skipping warehouse reset.") }}
    {% endif %}
  {% endif %}
{% endmacro %}

{#
Example schema.yml set up

- name: data_type_mock_table
      description: This table with mock data used for development.
      tests:
         - dbt_utils.unique_combination_of_columns:
            combination_of_columns:
              - the_float
              - the_varchar
            config:
              meta:
                warehouse_size: S
      columns:
        - name: the_float
          data_type: number 
          tests:
            - unique:
                config:
                  meta:
                    warehouse_name: DEV_S
        - name: the_varchar
          data_type: string
        - name: the_int
        - name: the_array
        - name: the_variant
        - name: the_date
        - name: the_timestamp
        - name: the_boolean

#}