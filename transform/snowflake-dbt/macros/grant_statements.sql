{% macro grant_statement() %}
    {% set output_schema = generate_schema_name(custom_schema) %}
    grant usage on schema {{ output_schema }} to role reporter;
    grant select on all tables in schema {{ output_schema }} to role reporter;
    grant select on all views in schema {{ output_schema }} to role reporter;
{% endmacro %}
