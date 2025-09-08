WITH source AS (
  SELECT *
  FROM GONG.GONG_DATA_CLOUD.emails
),

renamed AS (
  SELECT
    email_id::STRING                    AS email_id,
    workspace_id::STRING                AS workspace_id,
    thread_id::STRING                   AS thread_id,
    subject::STRING                     AS subject,
    body::STRING                        AS body,
    from_email::STRING                  AS from_email,
    from_name::STRING                   AS from_name,
    to_emails::VARIANT                  AS to_emails,
    cc_emails::VARIANT                  AS cc_emails,
    bcc_emails::VARIANT                 AS bcc_emails,
    direction::STRING                   AS direction,
    is_internal::BOOLEAN                AS is_internal,
    sent_date::TIMESTAMP                AS sent_at,
    received_date::TIMESTAMP            AS received_at,
    account_id::STRING                  AS account_id,
    deal_id::STRING                     AS deal_id,
    contact_id::STRING                  AS contact_id,
    user_id::STRING                     AS user_id,
    attachments::VARIANT                AS attachments,
    custom_fields::VARIANT              AS custom_fields,
    created_date::TIMESTAMP             AS created_at,
    updated_date::TIMESTAMP             AS updated_at,
    _fivetran_deleted::BOOLEAN          AS _fivetran_deleted,
    _fivetran_synced::TIMESTAMP         AS _fivetran_synced
  FROM source
)

SELECT * FROM renamed