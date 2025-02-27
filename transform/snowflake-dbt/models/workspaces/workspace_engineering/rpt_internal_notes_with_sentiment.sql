SELECT 
    SNOWFLAKE.CORTEX.SENTIMENT(NOTE) as comment_sentiment_rating,
    IFF(LEFT(internal_notes.note, 3) = ':x:' OR LEFT(internal_notes.note, 3) = '###' OR
            LEFT(internal_notes.note, 4) = '<!--', TRUE, FALSE)                                                                  as is_automated_comment,
        END as is_automated_comment,
    note_id
FROM PROD.workspace_engineering.internal_notes
WHERE created_at >= DATEADD(day, -60, CURRENT_DATE())
AND is_automated_comment = FALSE
