{{
  config(
    materialized = 'incremental',
    unique_key = 'fct_support_ticket_comment_sk',
    on_schema_change = 'sync_all_columns'
  )
}}

WITH source AS (

    SELECT *
    FROM {{ ref('zendesk_fivetran_ticket_comment_source') }}
    
    {% if is_incremental() %}
      WHERE created_at >= (SELECT MAX(created_at) FROM {{this}})
    {% endif %}

),

text_cleaning AS (

{{ remove_sensitive_data_from_zendesk_text_field('source', 'ticket_comment_body_text') }},

),


final AS (

  SELECT
      --ids
    {{ dbt_utils.generate_surrogate_key([
      'ticket_comment_id', 
      'created_at' 
    ]) }}                                 AS fct_support_ticket_comment_sk,
    ticket_comment_id                     AS dim_support_ticket_comment_id,
    ticket_id                             AS dim_support_ticket_id,
    user_id                               AS dim_support_user_id,

    --fields
    is_public,
    comment_submission_channel,
    
    -- Original field
    ticket_comment_body_text,
    
    -- Descriptive debugging columns showing what was scrubbed at each step
    original_text,
    signatures_removed,
    gitlab_paths_scrubbed,
    migration_logs_removed,
    ruby_paths_scrubbed,
    jwt_tokens_scrubbed,
    api_keys_scrubbed,
    db_connections_scrubbed,
    passwords_scrubbed,
    ipv4_addresses_scrubbed,
    mac_addresses_scrubbed,
    credit_cards_scrubbed,
    ssn_scrubbed,
    emails_scrubbed,
    phones_scrubbed,
    urls_scrubbed,
    numeric_ids_scrubbed,
    whitespace_cleaned,
    scrubbed_text

    --dates
    created_at                           
  FROM text_cleaning
)

SELECT *
FROM final
