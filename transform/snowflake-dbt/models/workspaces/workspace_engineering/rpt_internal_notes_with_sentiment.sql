{{
  config(
    materialized = 'table',
  )
}}

WITH issue_notes AS (

  SELECT
    internal_notes.note_id,
    internal_notes.note,
    internal_notes.noteable_id,
    internal_notes.noteable_type,
    internal_notes.system,
    SNOWFLAKE.CORTEX.SENTIMENT(internal_notes.note) AS comment_sentiment_rating,
    CASE 
      WHEN LEFT(internal_notes.note, 3) = ':x:' 
        OR LEFT(internal_notes.note, 3) = '###'
        OR LEFT(internal_notes.note, 4) = '<!--'
      THEN TRUE
      ELSE FALSE
    END AS is_automated_comment
  FROM {{ ref('internal_notes') }} AS internal_notes
  WHERE internal_notes.noteable_type = 'Issue'
    AND internal_notes.system = FALSE

), notes_sentiment AS (

SELECT DISTINCT
  issue_notes.note_id,
  issue_notes.comment_sentiment_rating,
  issue_notes.is_automated_comment
FROM {{ ref('internal_issues') }} AS internal_issues
LEFT JOIN issue_notes
  ON internal_issues.issue_id = issue_notes.noteable_id
WHERE issue_notes.is_automated_comment = FALSE

)
SELECT *
FROM notes_sentiment