{% macro mask_issue_content(field) %}

      CASE
        WHEN confidential ilike 'TRUE' THEN 'confidential issue - content masked'
        WHEN private_projects.visibility = 'not-public' THEN 'private/internal project - content masked'
        ELSE field
      END as field

{% endmacro %}