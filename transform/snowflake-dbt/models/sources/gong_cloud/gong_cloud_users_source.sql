WITH source AS (
  SELECT *
  FROM GONG.GONG_DATA_CLOUD.users
),

renamed AS (
  SELECT
    user_id::STRING                     AS user_id,
    workspace_id::STRING                AS workspace_id,
    email::STRING                       AS email,
    first_name::STRING                  AS first_name,
    last_name::STRING                   AS last_name,
    full_name::STRING                   AS full_name,
    title::STRING                       AS title,
    department::STRING                  AS department,
    team_id::STRING                     AS team_id,
    manager_user_id::STRING             AS manager_user_id,
    phone::STRING                       AS phone,
    timezone::STRING                    AS timezone,
    language::STRING                    AS language,
    role::STRING                        AS role,
    permissions::VARIANT                AS permissions,
    is_active::BOOLEAN                  AS is_active,
    is_admin::BOOLEAN                   AS is_admin,
    last_login_date::TIMESTAMP          AS last_login_at,
    created_date::TIMESTAMP             AS created_at,
    updated_date::TIMESTAMP             AS updated_at,
    custom_fields::VARIANT              AS custom_fields,
    _fivetran_deleted::BOOLEAN          AS _fivetran_deleted,
    _fivetran_synced::TIMESTAMP         AS _fivetran_synced
  FROM source
)

SELECT * FROM renamed