WITH source AS (
  SELECT *
  FROM GONG.GONG_DATA_CLOUD.crm_activities
),

renamed AS (
  SELECT
    activity_id::STRING                 AS activity_id,
    workspace_id::STRING                AS workspace_id,
    crm_activity_id::STRING             AS crm_activity_id,
    crm_system::STRING                  AS crm_system,
    activity_type::STRING               AS activity_type,
    subject::STRING                     AS subject,
    description::STRING                 AS description,
    status::STRING                      AS status,
    priority::STRING                    AS priority,
    owner_user_id::STRING               AS owner_user_id,
    account_id::STRING                  AS account_id,
    contact_id::STRING                  AS contact_id,
    deal_id::STRING                     AS deal_id,
    call_id::STRING                     AS call_id,
    email_id::STRING                    AS email_id,
    due_date::TIMESTAMP                 AS due_date,
    completed_date::TIMESTAMP           AS completed_date,
    created_date::TIMESTAMP             AS created_at,
    updated_date::TIMESTAMP             AS updated_at,
    sync_status::STRING                 AS sync_status,
    last_sync_date::TIMESTAMP           AS last_sync_at,
    _fivetran_deleted::BOOLEAN          AS _fivetran_deleted,
    _fivetran_synced::TIMESTAMP         AS _fivetran_synced
  FROM source
)

SELECT * FROM renamed