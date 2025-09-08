WITH source AS (
  SELECT *
  FROM GONG.GONG_DATA_CLOUD.contacts
),

renamed AS (
  SELECT
    contact_id::STRING                  AS contact_id,
    workspace_id::STRING                AS workspace_id,
    account_id::STRING                  AS account_id,
    first_name::STRING                  AS first_name,
    last_name::STRING                   AS last_name,
    full_name::STRING                   AS full_name,
    email::STRING                       AS email,
    phone::STRING                       AS phone,
    mobile_phone::STRING                AS mobile_phone,
    title::STRING                       AS title,
    department::STRING                  AS department,
    seniority_level::STRING             AS seniority_level,
    linkedin_url::STRING                AS linkedin_url,
    owner_user_id::STRING               AS owner_user_id,
    created_date::TIMESTAMP             AS created_at,
    updated_date::TIMESTAMP             AS updated_at,
    last_activity_date::TIMESTAMP       AS last_activity_at,
    custom_fields::VARIANT              AS custom_fields,
    crm_contact_id::STRING              AS crm_contact_id,
    crm_system::STRING                  AS crm_system,
    is_active::BOOLEAN                  AS is_active,
    _fivetran_deleted::BOOLEAN          AS _fivetran_deleted,
    _fivetran_synced::TIMESTAMP         AS _fivetran_synced
  FROM source
)

SELECT * FROM renamed