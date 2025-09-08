WITH source AS (
  SELECT *
  FROM GONG.GONG_DATA_CLOUD.call_action_items
),

renamed AS (
  SELECT
    action_item_id::STRING              AS action_item_id,
    call_id::STRING                     AS call_id,
    workspace_id::STRING                AS workspace_id,
    description::STRING                 AS description,
    assignee_user_id::STRING            AS assignee_user_id,
    assignee_name::STRING               AS assignee_name,
    due_date::DATE                      AS due_date,
    status::STRING                      AS status,
    priority::STRING                    AS priority,
    start_time::NUMBER                  AS start_time_seconds,
    end_time::NUMBER                    AS end_time_seconds,
    confidence_score::NUMBER            AS confidence_score,
    context::STRING                     AS context,
    created_date::TIMESTAMP             AS created_at,
    updated_date::TIMESTAMP             AS updated_at,
    completed_date::TIMESTAMP           AS completed_at,
    _fivetran_deleted::BOOLEAN          AS _fivetran_deleted,
    _fivetran_synced::TIMESTAMP         AS _fivetran_synced
  FROM source
)

SELECT * FROM renamed