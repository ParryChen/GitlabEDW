

{% macro resume_warehouse(run, warehouse) %}
    {% if run == true %}
    {{ log_info(dbt_utils.log_info("Executing resume_warehouse macro...")) }}
        alter warehouse {{warehouse}} resume
    {% else %}
        select 1 as test
    {% endif %}
{% endmacro %}

{% macro suspend_warehouse(run, warehouse) %}
    {% if run == true %}
    {{ log_info(dbt_utils.log_info("Executing suspend_warehouse macro")) }}
        alter warehouse {{warehouse}} suspend
    {% else %}
        select 1 as test
    {% endif %}
{% endmacro %}
