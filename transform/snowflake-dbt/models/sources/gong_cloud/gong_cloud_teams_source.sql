WITH source AS (
  SELECT *
  FROM GONG.GONG_DATA_CLOUD.teams
),

renamed AS (
  SELECT
    team_id::STRING                     AS team_id,
    workspace_id::STRING                AS workspace_id,
    name::STRING                        AS team_name,
    description::STRING                 AS description,
    manager_user_id::STRING             AS manager_user_id,
    parent_team_id::STRING              AS parent_team_id,
    is_active::BOOLEAN                  AS is_active,
    member_count::NUMBER                AS member_count,
    settings::VARIANT                   AS settings,
    created_date::TIMESTAMP             AS created_at,
    updated_date::TIMESTAMP             AS updated_at,
    _fivetran_deleted::BOOLEAN          AS _fivetran_deleted,
    _fivetran_synced::TIMESTAMP         AS _fivetran_synced
  FROM source
)

SELECT * FROM renamed