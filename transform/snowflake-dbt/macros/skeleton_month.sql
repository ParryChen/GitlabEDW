{% macro skeleton_month() %}

SELECT DISTINCT
  first_day_of_month AS skeleton_month
FROM {{ ref('date_details') }}
WHERE first_day_of_month < CURRENT_DATE

{% endmacro %}
