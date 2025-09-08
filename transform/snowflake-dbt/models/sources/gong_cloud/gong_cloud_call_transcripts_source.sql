WITH source AS (
  SELECT *
  FROM GONG.GONG_DATA_CLOUD.call_transcripts
),

renamed AS (
  SELECT
    transcript_id::STRING               AS transcript_id,
    call_id::STRING                     AS call_id,
    workspace_id::STRING                AS workspace_id,
    speaker_id::STRING                  AS speaker_id,
    speaker_name::STRING                AS speaker_name,
    speaker_email::STRING               AS speaker_email,
    is_company_speaker::BOOLEAN         AS is_company_speaker,
    start_time::NUMBER                  AS start_time_seconds,
    end_time::NUMBER                    AS end_time_seconds,
    duration::NUMBER                    AS duration_seconds,
    text::STRING                        AS text,
    confidence_score::NUMBER            AS confidence_score,
    language::STRING                    AS language,
    sentiment::STRING                   AS sentiment,
    sentiment_score::NUMBER             AS sentiment_score,
    created_date::TIMESTAMP             AS created_at,
    updated_date::TIMESTAMP             AS updated_at,
    _fivetran_deleted::BOOLEAN          AS _fivetran_deleted,
    _fivetran_synced::TIMESTAMP         AS _fivetran_synced
  FROM source
)

SELECT * FROM renamed