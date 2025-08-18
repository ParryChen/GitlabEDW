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

  {{ remove_sensitive_data_from_zendesk_text_field('source', ['ticket_comment_body_text'], 'ticket_comment_id') }},

),


final AS (

  SELECT
      --ids
    {{ dbt_utils.generate_surrogate_key([
      'source.ticket_comment_id', 
      'source.created_at' 
    ]) }}                                        AS fct_support_ticket_comment_sk,
    source.ticket_comment_id                     AS dim_support_ticket_comment_id,
    source.ticket_id                             AS dim_support_ticket_id,
    source.user_id                               AS dim_support_user_id,

    --fields
    source.is_public,
    source.comment_submission_channel,
    text_cleaning.ticket_comment_body_text_scrubbed AS ticket_comment_body_text, -- sensitive data removed using remove_sensitive_data_from_zendesk_text_field macro

    --dates
    created_at                           
  FROM source
  LEFT JOIN text_cleaning
    ON source.ticket_comment_id = text_cleaning.ticket_comment_id
)

SELECT *
FROM final
limit 200 -- testing
