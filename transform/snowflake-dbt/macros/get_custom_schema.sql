{% macro generate_schema_name(custom_schema_name=none) -%}
    {%- set default_schema = target.schema -%}
    {%- if custom_schema_name is none -%} -- emilie_scratch_staging (not surfaced in looker)
        {{ default_schema }}_staging
    {%- elif target.name == 'dev' and custom_schema_name is not none -%} -- emilie_analytics
    	{{ default_schema }}_{{ custom_schema_name | trim }}
    {%- else -%} --analytics
        {{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
