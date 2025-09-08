WITH source AS (
  SELECT *
  FROM GONG.GONG_DATA_CLOUD.call_topics
),

renamed AS (
  SELECT
    call_topic_id::STRING               AS call_topic_id,
    call_id::STRING                     AS call_id,
    workspace_id::STRING                AS workspace_id,
    topic_name::STRING                  AS topic_name,
    topic_category::STRING              AS topic_category,
    start_time::NUMBER                  AS start_time_seconds,
    end_time::NUMBER                    AS end_time_seconds,
    duration::NUMBER                    AS duration_seconds,
    confidence_score::NUMBER            AS confidence_score,
    speaker_id::STRING                  AS speaker_id,
    speaker_name::STRING                AS speaker_name,
    is_company_speaker::BOOLEAN         AS is_company_speaker,
    context::STRING                     AS context,
    created_date::TIMESTAMP             AS created_at,
    updated_date::TIMESTAMP             AS updated_at,
    _fivetran_deleted::BOOLEAN          AS _fivetran_deleted,
    _fivetran_synced::TIMESTAMP         AS _fivetran_synced
  FROM source
)

SELECT * FROM renamed