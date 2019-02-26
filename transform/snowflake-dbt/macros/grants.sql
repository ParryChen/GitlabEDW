{% set schema_list_types_dev = [{{ target.schema }}_meta, 
							{{ target.schema }}_analytics] %}

{% set schema_list_types_prod = [{{ target.schema }}_meta, {{ target.schema }}] %}						

{% macro grant_usage_to_schemas(schema_name) %}
    {%- if target.name == 'dev' -%}
	  {% for schema_name in schema_list_types_dev -%}
	    grant usage on schema {{ schema_name }} to role reporter;
		grant select on all tables in schema {{ schema_name }} to role reporter;
	    grant select on all views in schema {{ schema_name }} to role reporter;
	  {% endfor %}
  	{%- else -%} 
  	  {% for schema_name in schema_list_types_prod -%}
		grant usage on schema {{ schema }} to role looker_reporter;
		grant select on all tables in schema {{ schema }} to role looker_reporter;
		grant select on all views in schema {{ schema }} to role looker_reporter;
	  {% endfor %}
	{%- endif -%}
{% endmacro %} 
