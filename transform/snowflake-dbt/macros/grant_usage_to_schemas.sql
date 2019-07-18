{%- macro grant_usage_to_schemas(schema_name, rolename=reporter) -%}
	{%- set schema_name = target.schema -%}
    {%- set roles = ['reporter','analyst_finance','analyst_growth','analyst_core','analyst_sensitive']-%}

	{%- for role_name in roles -%}

		{%- if target.name == 'ci' -%}
			grant usage on schema {{ schema_name }} to role {{ role_name }};
			grant select on all tables in schema {{ schema_name }} to role {{ role_name }};
			grant select on future tables in schema {{ schema_name }} to role {{ role_name }};
			grant select on all views in schema {{ schema_name }} to role {{ role_name }};
			grant select on future views in schema {{ schema_name }} to role {{ role_name }};
			grant usage on schema {{ schema_name }}_meta to role {{ role_name }};
			grant select on all tables in schema {{ schema_name }}_meta to role {{ role_name }};
			grant select on future tables in schema {{ schema_name }}_meta to role {{ role_name }};
			grant select on all views in schema {{ schema_name }}_meta to role {{ role_name }};
			grant select on future views in schema {{ schema_name }}_meta to role {{ role_name }};
		{%- endif -%}

		{%- if target.name == 'ci' and rolename != 'reporter' -%}
			grant usage on schema {{ schema_name }}_staging to role {{ role_name }};
			grant select on all tables in schema {{ schema_name }}_staging to role {{ role_name }};
			grant select on future tables in schema {{ schema_name }}_staging to role {{ role_name }};
			grant select on all views in schema {{ schema_name }}_staging to role {{ role_name }};
			grant select on future views in schema {{ schema_name }}_staging to role {{ role_name }};
		{%- endif -%}

		{%- if target.name == 'ci' and rolename == 'analyst_sensitive' -%}
			grant usage on schema sensitive to role {{ role_name }};
			grant select on all tables in schema sensitive to role {{ role_name }};
			grant select on future tables in schema sensitive to role {{ role_name }};
			grant select on all views in schema sensitive to role {{ role_name }};
			grant select on future views in schema sensitive to role {{ role_name }};
		{%- endif -%}

	{%- endfor -%}

{%- endmacro -%} 
