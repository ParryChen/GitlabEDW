WITH source AS (
  SELECT *
  FROM GONG.GONG_DATA_CLOUD.call_trackers
),

renamed AS (
  SELECT
    call_tracker_id::STRING             AS call_tracker_id,
    call_id::STRING                     AS call_id,
    tracker_id::STRING                  AS tracker_id,
    workspace_id::STRING                AS workspace_id,
    tracker_name::STRING                AS tracker_name,
    tracker_type::STRING                AS tracker_type,
    phrase::STRING                      AS phrase,
    speaker_id::STRING                  AS speaker_id,
    speaker_name::STRING                AS speaker_name,
    is_company_speaker::BOOLEAN         AS is_company_speaker,
    start_time::NUMBER                  AS start_time_seconds,
    end_time::NUMBER                    AS end_time_seconds,
    confidence_score::NUMBER            AS confidence_score,
    context::STRING                     AS context,
    match_type::STRING                  AS match_type,
    created_date::TIMESTAMP             AS created_at,
    updated_date::TIMESTAMP             AS updated_at,
    _fivetran_deleted::BOOLEAN          AS _fivetran_deleted,
    _fivetran_synced::TIMESTAMP         AS _fivetran_synced
  FROM source
)

SELECT * FROM renamed