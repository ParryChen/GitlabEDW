WITH source AS (
  SELECT *
  FROM GONG.GONG_DATA_CLOUD.trackers
),

renamed AS (
  SELECT
    tracker_id::STRING                  AS tracker_id,
    workspace_id::STRING                AS workspace_id,
    name::STRING                        AS tracker_name,
    description::STRING                 AS description,
    type::STRING                        AS tracker_type,
    category::STRING                    AS category,
    keywords::VARIANT                   AS keywords,
    phrases::VARIANT                    AS phrases,
    is_active::BOOLEAN                  AS is_active,
    is_public::BOOLEAN                  AS is_public,
    owner_user_id::STRING               AS owner_user_id,
    created_by_user_id::STRING          AS created_by_user_id,
    created_date::TIMESTAMP             AS created_at,
    updated_date::TIMESTAMP             AS updated_at,
    last_used_date::TIMESTAMP           AS last_used_at,
    usage_count::NUMBER                 AS usage_count,
    _fivetran_deleted::BOOLEAN          AS _fivetran_deleted,
    _fivetran_synced::TIMESTAMP         AS _fivetran_synced
  FROM source
)

SELECT * FROM renamed