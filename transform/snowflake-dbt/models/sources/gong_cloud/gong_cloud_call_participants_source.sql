WITH source AS (
  SELECT *
  FROM GONG.GONG_DATA_CLOUD.call_participants
),

renamed AS (
  SELECT
    call_participant_id::STRING         AS call_participant_id,
    call_id::STRING                     AS call_id,
    workspace_id::STRING                AS workspace_id,
    user_id::STRING                     AS user_id,
    contact_id::STRING                  AS contact_id,
    name::STRING                        AS participant_name,
    email::STRING                       AS email,
    phone::STRING                       AS phone,
    title::STRING                       AS title,
    company::STRING                     AS company,
    is_organizer::BOOLEAN               AS is_organizer,
    is_presenter::BOOLEAN               AS is_presenter,
    participation_type::STRING          AS participation_type,
    join_time::TIMESTAMP                AS join_time,
    leave_time::TIMESTAMP               AS leave_time,
    duration_seconds::NUMBER            AS duration_seconds,
    talk_time_seconds::NUMBER           AS talk_time_seconds,
    talk_time_percentage::NUMBER        AS talk_time_percentage,
    created_date::TIMESTAMP             AS created_at,
    updated_date::TIMESTAMP             AS updated_at,
    _fivetran_deleted::BOOLEAN          AS _fivetran_deleted,
    _fivetran_synced::TIMESTAMP         AS _fivetran_synced
  FROM source
)

SELECT * FROM renamed