{{ config(schema='analytics') }}

{% set names = ['pings_version_checks_version', 'pings_version_checks_tappg'] %}

with {% for name in names %} {{name}} as (
    SELECT *
    FROM {{ref(name)}}
    WHERE hostname != 'staging.gitlab.com'
), {%- endfor -%} unioned as (

{%- for name in names -%} 
    SELECT *
    FROM {{name}}
    WHERE hostname != 'staging.gitlab.com'
    {% if not loop.last %} UNION ALL {% endif %}
{%- endfor -%}

)

SELECT * 
FROM unioned
{{ dbt_utils.group_by(n=7) }}