WITH source AS (
  SELECT *
  FROM GONG.GONG_DATA_CLOUD.meetings
),

renamed AS (
  SELECT
    meeting_id::STRING                  AS meeting_id,
    workspace_id::STRING                AS workspace_id,
    title::STRING                       AS title,
    description::STRING                 AS description,
    meeting_type::STRING                AS meeting_type,
    location::STRING                    AS location,
    meeting_url::STRING                 AS meeting_url,
    organizer_user_id::STRING           AS organizer_user_id,
    organizer_email::STRING             AS organizer_email,
    start_time::TIMESTAMP               AS start_time,
    end_time::TIMESTAMP                 AS end_time,
    duration_minutes::NUMBER            AS duration_minutes,
    timezone::STRING                    AS timezone,
    is_recurring::BOOLEAN               AS is_recurring,
    recurrence_pattern::STRING          AS recurrence_pattern,
    account_id::STRING                  AS account_id,
    deal_id::STRING                     AS deal_id,
    status::STRING                      AS status,
    created_date::TIMESTAMP             AS created_at,
    updated_date::TIMESTAMP             AS updated_at,
    _fivetran_deleted::BOOLEAN          AS _fivetran_deleted,
    _fivetran_synced::TIMESTAMP         AS _fivetran_synced
  FROM source
)

SELECT * FROM renamed