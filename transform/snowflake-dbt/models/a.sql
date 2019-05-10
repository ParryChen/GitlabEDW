-- depends_on: {{ ref('sfdc_opportunity_xf') }}

{%- set values = get_column_values() -%}

{% for i in values %}
i
{% endfor %}
