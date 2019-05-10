{#
This macro fetches the unique values for `column` in the table `table`

Arguments:
    table: A model `ref`, or a schema.table string for the table to query (Required)
    column: The column to query for unique values
    max_records: If provided, the maximum number of unique records to return (default: none)

Returns:
    A list of distinct values for the specified columns
#}

{% macro get_column_values() -%}

    {%- call statement('get_column_values', fetch_result=True) %}
    {{ log("Start sql execution..", info=True) }}
        select
            sales_type as value

        from {{ref('sfdc_opportunity_xf')}}
        group by 1
        order by count(*) desc

        {% if max_records is not none %}
        limit 10
        {% endif %}
    {{ log("End sql execution..", info=True) }}
    {%- endcall -%}

    {%- set value_list = load_result('get_column_values') -%}
    {{ log("Printing value list..", info=True) }}
    {{ log(value_list, info=True) }}
    {{ log("End value list..", info=True) }}

    {%- if value_list and value_list['data'] -%}
        {%- set values = value_list['data'] | map(attribute=0) | list %}
        {{ return(values) }}
    {%- else -%}
        {{ return([]) }}
    {%- endif -%}

{%- endmacro %}
