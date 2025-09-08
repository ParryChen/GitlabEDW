WITH source AS (
  SELECT *
  FROM GONG.GONG_DATA_CLOUD.scorecards
),

renamed AS (
  SELECT
    scorecard_id::STRING                AS scorecard_id,
    workspace_id::STRING                AS workspace_id,
    call_id::STRING                     AS call_id,
    user_id::STRING                     AS user_id,
    evaluator_user_id::STRING           AS evaluator_user_id,
    scorecard_template_id::STRING       AS scorecard_template_id,
    template_name::STRING               AS template_name,
    total_score::NUMBER                 AS total_score,
    max_score::NUMBER                   AS max_score,
    score_percentage::NUMBER            AS score_percentage,
    status::STRING                      AS status,
    evaluation_date::TIMESTAMP          AS evaluation_date,
    comments::STRING                    AS comments,
    questions::VARIANT                  AS questions,
    created_date::TIMESTAMP             AS created_at,
    updated_date::TIMESTAMP             AS updated_at,
    _fivetran_deleted::BOOLEAN          AS _fivetran_deleted,
    _fivetran_synced::TIMESTAMP         AS _fivetran_synced
  FROM source
)

SELECT * FROM renamed