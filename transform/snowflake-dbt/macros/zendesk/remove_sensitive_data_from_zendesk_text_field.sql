{% macro remove_sensitive_data_from_zendesk_text_fields(source_relation, column_names, id_column) %}

SELECT 
  {{ id_column }},
  
  {% for column_name in column_names %}
  -- Original text for {{ column_name }}
  COALESCE({{ column_name }}, '') AS {{ column_name }}_original_text,
  
  -- Apply scrubbing transformations for {{ column_name }}
  TRIM(
    REGEXP_REPLACE(
      COALESCE({{ column_name }}, ''),
      '_{5,}[^_]*_{5,}|Viele Grüße[\\s\\S]*?DE\\d+|Gesellschaft:[\\s\\S]*?USt\\.-IdNr\\. DE\\d+|Best Regards,[\\s\\S]*?GitLab Support[\\s\\S]*?doing!',
      '', 1, 0, 'si'
    )
  ) AS {{ column_name }}_signatures_removed,
  
  REGEXP_REPLACE(
    {{ column_name }}_signatures_removed,
    '/opt/gitlab/embedded/service/gitlab-rails[^\\s]*',
    '[GITLAB_PATH]', 1, 0, 'i'
  ) AS {{ column_name }}_gitlab_paths_scrubbed,
  
  REGEXP_REPLACE(
    {{ column_name }}_gitlab_paths_scrubbed,
    'main:\\s*--[^\\n]*',
    '', 1, 0, 'i'
  ) AS {{ column_name }}_migration_logs_removed,
  
  REGEXP_REPLACE(
    {{ column_name }}_migration_logs_removed,
    '/[\\w\\-\\./]+\\.rb:\\d+',
    '[PATH]', 1, 0, 'i'
  ) AS {{ column_name }}_ruby_paths_scrubbed,
  
  REGEXP_REPLACE(
    {{ column_name }}_ruby_paths_scrubbed,
    'eyJ[A-Za-z0-9]{20,}\\.[A-Za-z0-9]{10,}\\.[A-Za-z0-9]{10,}', 
    '[JWT_TOKEN]', 1, 0, 'i'
  ) AS {{ column_name }}_jwt_tokens_scrubbed,

  REGEXP_REPLACE(
    {{ column_name }}_jwt_tokens_scrubbed,
    '(mysql|postgresql|postgres|mongodb|redis|sqlite)://', 
    '[DB_CONNECTION]', 1, 0, 'i'
  ) AS {{ column_name }}_db_connections_scrubbed,
  
  REGEXP_REPLACE(
    {{ column_name }}_db_connections_scrubbed,
    '(password|pwd|pass)[:=][A-Za-z0-9]{3,}', 
    '[CREDENTIAL]', 1, 0, 'i'
  ) AS {{ column_name }}_passwords_scrubbed,
  
  REGEXP_REPLACE(
    {{ column_name }}_passwords_scrubbed,
    '[0-9]{1,3}\\.[0-9]{1,3}\\.[0-9]{1,3}\\.[0-9]{1,3}', 
    '[IP_ADDRESS]', 1, 0, 'i'
  ) AS {{ column_name }}_ipv4_addresses_scrubbed,
  
  REGEXP_REPLACE(
    {{ column_name }}_ipv4_addresses_scrubbed,
    '[0-9A-Fa-f]{2}:[0-9A-Fa-f]{2}:[0-9A-Fa-f]{2}:[0-9A-Fa-f]{2}:[0-9A-Fa-f]{2}:[0-9A-Fa-f]{2}', 
    '[MAC_ADDRESS]', 1, 0, 'i'
  ) AS {{ column_name }}_mac_addresses_scrubbed,
  
  REGEXP_REPLACE(
    {{ column_name }}_mac_addresses_scrubbed,
    '[0-9]{4}[\\s-][0-9]{4}[\\s-][0-9]{4}[\\s-][0-9]{4}', 
    '[CARD_NUMBER]', 1, 0, 'i'
  ) AS {{ column_name }}_credit_cards_scrubbed,
  
  REGEXP_REPLACE(
    {{ column_name }}_credit_cards_scrubbed,
    '[0-9]{3}-[0-9]{2}-[0-9]{4}', 
    '[SSN]', 1, 0, 'i'
  ) AS {{ column_name }}_ssn_scrubbed,

  REGEXP_REPLACE(
    {{ column_name }}_ssn_scrubbed,
    '[A-Za-z0-9._]+@[A-Za-z0-9.]+\\.[A-Za-z]{2,4}', 
    '[EMAIL]', 1, 0, 'i'
  ) AS {{ column_name }}_emails_scrubbed,
  
  REGEXP_REPLACE(
    {{ column_name }}_emails_scrubbed,
    '[0-9]{3}[\\s.-][0-9]{3}[\\s.-][0-9]{4}', 
    '[PHONE]', 1, 0, 'i'
  ) AS {{ column_name }}_phones_scrubbed,
  
  REGEXP_REPLACE(
    {{ column_name }}_phones_scrubbed,
    'https?://[^\\s]+|www\\.[^\\s]+', 
    '[URL]', 1, 0, 'i'
  ) AS {{ column_name }}_urls_scrubbed,
  
  REGEXP_REPLACE(
    {{ column_name }}_urls_scrubbed,
    '\\b\\d{11,}\\b', 
    '[ID]', 1, 0, 'i'
  ) AS {{ column_name }}_numeric_ids_scrubbed,
  
  TRIM(
    REGEXP_REPLACE(
      {{ column_name }}_numeric_ids_scrubbed,
      '\\s+', 
      ' ', 1, 0, 'i'
    )
  ) AS {{ column_name }}_whitespace_cleaned,
  
  CASE 
    WHEN {{ column_name }}_whitespace_cleaned = '' OR {{ column_name }}_whitespace_cleaned IS NULL THEN NULL 
    ELSE {{ column_name }}_whitespace_cleaned 
  END AS {{ column_name }}_scrubbed
  
  {% if not loop.last %},{% endif %}
  {% endfor %}
  
FROM {{ source_relation }}

{% endmacro %}