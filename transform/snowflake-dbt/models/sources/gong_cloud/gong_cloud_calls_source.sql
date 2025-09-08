WITH source AS (
  SELECT *
  FROM GONG.GONG_DATA_CLOUD.calls
),

renamed AS (
  SELECT
    call_id::STRING                     AS call_id,
    workspace_id::STRING                AS workspace_id,
    title::STRING                       AS title,
    url::STRING                         AS url,
    meeting_url::STRING                 AS meeting_url,
    client_unique_id::STRING            AS client_unique_id,
    direction::STRING                   AS direction,
    scope::STRING                       AS scope,
    purpose::STRING                     AS purpose,
    is_private::BOOLEAN                 AS is_private,
    duration::NUMBER                    AS duration_seconds,
    scheduled_date::TIMESTAMP           AS scheduled_at,
    started_date::TIMESTAMP             AS started_at,
    ended_date::TIMESTAMP               AS ended_at,
    created_date::TIMESTAMP             AS created_at,
    updated_date::TIMESTAMP             AS updated_at,
    languages::VARIANT                  AS languages,
    media::VARIANT                      AS media,
    media_audio_url::STRING             AS media_audio_url,
    media_video_url::STRING             AS media_video_url,
    systems::VARIANT                    AS systems,
    custom_data::VARIANT                AS custom_data,
    participants::VARIANT               AS participants,
    company_question_count::NUMBER      AS company_question_count,
    non_company_question_count::NUMBER  AS non_company_question_count,
    sdr_disposition::STRING             AS sdr_disposition,
    call_outcome::STRING                AS call_outcome,
    call_type::STRING                   AS call_type,
    primary_user_id::STRING             AS primary_user_id,
    account_id::STRING                  AS account_id,
    deal_id::STRING                     AS deal_id,
    _fivetran_deleted::BOOLEAN          AS _fivetran_deleted,
    _fivetran_synced::TIMESTAMP         AS _fivetran_synced
  FROM source
)

SELECT * FROM renamed