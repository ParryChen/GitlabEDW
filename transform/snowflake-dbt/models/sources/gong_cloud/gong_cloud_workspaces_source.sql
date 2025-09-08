WITH source AS (
  SELECT *
  FROM GONG.GONG_DATA_CLOUD.workspaces
),

renamed AS (
  SELECT
    workspace_id::STRING                AS workspace_id,
    name::STRING                        AS workspace_name,
    description::STRING                 AS description,
    timezone::STRING                    AS timezone,
    language::STRING                    AS language,
    currency::STRING                    AS currency,
    is_active::BOOLEAN                  AS is_active,
    settings::VARIANT                   AS settings,
    integrations::VARIANT               AS integrations,
    created_date::TIMESTAMP             AS created_at,
    updated_date::TIMESTAMP             AS updated_at,
    _fivetran_deleted::BOOLEAN          AS _fivetran_deleted,
    _fivetran_synced::TIMESTAMP         AS _fivetran_synced
  FROM source
)

SELECT * FROM renamed