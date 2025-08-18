{% macro remove_sensitive_data_from_zendesk_text_field(source_relation, column_name) %}

SELECT 
  *,
  
  COALESCE({{ column_name }}, '') AS original_text,
  
  TRIM(
    REGEXP_REPLACE(
      COALESCE({{ column_name }}, ''),
      '_{5,}[^_]*_{5,}|Viele Grüße[\\s\\S]*?DE\\d+|Gesellschaft:[\\s\\S]*?USt\\.-IdNr\\. DE\\d+|Best Regards,[\\s\\S]*?GitLab Support[\\s\\S]*?doing!',
      '', 1, 0, 'si'
    )
  ) AS signatures_removed,
  
  REGEXP_REPLACE(
    signatures_removed,
    '/opt/gitlab/embedded/service/gitlab-rails[^\\s]*',
    '[GITLAB_PATH]', 1, 0, 'i'
  ) AS gitlab_paths_scrubbed,
  
  REGEXP_REPLACE(
    gitlab_paths_scrubbed,
    'main:\\s*--[^\\n]*',
    '', 1, 0, 'i'
  ) AS migration_logs_removed,
  
  REGEXP_REPLACE(
    migration_logs_removed,
    '/[\\w\\-\\./]+\\.rb:\\d+',
    '[PATH]', 1, 0, 'i'
  ) AS ruby_paths_scrubbed,
  
  REGEXP_REPLACE(
    ruby_paths_scrubbed,
    'eyJ[A-Za-z0-9]{20,}\\.[A-Za-z0-9]{10,}\\.[A-Za-z0-9]{10,}', 
    '[JWT_TOKEN]', 1, 0, 'i'
  ) AS jwt_tokens_scrubbed,
  
  jwt_tokens_scrubbed AS api_keys_scrubbed,
  
  REGEXP_REPLACE(
    api_keys_scrubbed,
    '(mysql|postgresql|postgres|mongodb|redis|sqlite)://', 
    '[DB_CONNECTION]', 1, 0, 'i'
  ) AS db_connections_scrubbed,
  
  REGEXP_REPLACE(
    db_connections_scrubbed,
    '(password|pwd|pass)[:=][A-Za-z0-9]{3,}', 
    '[CREDENTIAL]', 1, 0, 'i'
  ) AS passwords_scrubbed,
  
  REGEXP_REPLACE(
    passwords_scrubbed,
    '[0-9]{1,3}\\.[0-9]{1,3}\\.[0-9]{1,3}\\.[0-9]{1,3}', 
    '[IP_ADDRESS]', 1, 0, 'i'
  ) AS ipv4_addresses_scrubbed,
  
  REGEXP_REPLACE(
    ipv4_addresses_scrubbed,
    '[0-9A-Fa-f]{2}:[0-9A-Fa-f]{2}:[0-9A-Fa-f]{2}:[0-9A-Fa-f]{2}:[0-9A-Fa-f]{2}:[0-9A-Fa-f]{2}', 
    '[MAC_ADDRESS]', 1, 0, 'i'
  ) AS mac_addresses_scrubbed,
  
  REGEXP_REPLACE(
    mac_addresses_scrubbed,
    '[0-9]{4}[\\s-][0-9]{4}[\\s-][0-9]{4}[\\s-][0-9]{4}', 
    '[CARD_NUMBER]', 1, 0, 'i'
  ) AS credit_cards_scrubbed,
  
  REGEXP_REPLACE(
    credit_cards_scrubbed,
    '[0-9]{3}-[0-9]{2}-[0-9]{4}', 
    '[SSN]', 1, 0, 'i'
  ) AS ssn_scrubbed,

  REGEXP_REPLACE(
    ssn_scrubbed,
    '[A-Za-z0-9._]+@[A-Za-z0-9.]+\\.[A-Za-z]{2,4}', 
    '[EMAIL]', 1, 0, 'i'
  ) AS emails_scrubbed,
  
  REGEXP_REPLACE(
    emails_scrubbed,
    '[0-9]{3}[\\s.-][0-9]{3}[\\s.-][0-9]{4}', 
    '[PHONE]', 1, 0, 'i'
  ) AS phones_scrubbed,
  
  REGEXP_REPLACE(
    phones_scrubbed,
    'https?://[^\\s]+|www\\.[^\\s]+', 
    '[URL]', 1, 0, 'i'
  ) AS urls_scrubbed,
  
  REGEXP_REPLACE(
    urls_scrubbed,
    '\\b\\d{11,}\\b', 
    '[ID]', 1, 0, 'i'
  ) AS numeric_ids_scrubbed,
  
  TRIM(
    REGEXP_REPLACE(
      numeric_ids_scrubbed,
      '\\s+', 
      ' ', 1, 0, 'i'
    )
  ) AS whitespace_cleaned,
  
  CASE 
    WHEN whitespace_cleaned = '' OR whitespace_cleaned IS NULL THEN NULL 
    ELSE whitespace_cleaned 
  END AS scrubbed_text
  
FROM {{ source_relation }}

{% endmacro %}