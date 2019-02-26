{% macro grant_usage_to_schemas(schema_name, rolename='reporter') %}
{% set schema_list_types_prod = [{{ target.schema }}_meta, {{ target.schema }}] %}
{% set schema_list_types_dev = [{{ target.schema }}_meta, {{ target.schema }}_analytics] %}
    {%- if target.name == 'dev' -%}
	  {% for schema_name in schema_list_types_dev -%}
	    grant usage on schema {{ schema_name }} to role {{rolename}};
		grant select on all tables in schema {{ schema_name }} to role {{rolename}};
	    grant select on all views in schema {{ schema_name }} to role {{rolename}};
	  {% endfor %}
  	{%- else -%} 
  	  {% set rolenames = [reporter, looker_reporter] %}
  	  {% for schema_name in schema_list_types_prod -%}
  	  	  {% for roles in rolenames -%}
			grant usage on schema {{ schema }} to role looker_reporter;
			grant select on all tables in schema {{ schema }} to role looker_reporter;
			grant select on all views in schema {{ schema }} to role looker_reporter;
		  {% endfor %}
	  {% endfor %}
	{%- endif -%}
{% endmacro %} 
