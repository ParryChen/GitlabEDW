SELECT
    SNOWFLAKE.CORTEX.SENTIMENT(NOTE) as comment_sentiment_rating,
    IFF(LEFT(internal_notes.note, 3) = ':x:' OR LEFT(internal_notes.note, 3) = '###' OR
            LEFT(internal_notes.note, 4) = '<!--', TRUE, FALSE)
            as is_automated_comment,
    note_id
FROM PROD.restricted_safe_common_mart_product.rpt_user_request_crm_account_issue_epic user_epic
LEFT JOIN PROD.WORKSPACE_ENGINEERING.internal_issues
ON user_epic.issue_id = internal_issues.issue_id
LEFT JOIN   PROD.workspace_engineering.internal_notes
on internal_issues.ISSUE_ID = internal_notes.NOTEABLE_ID
WHERE created_at >= DATEADD(day, -60, CURRENT_DATE())
    AND IS_PART_OF_PRODUCT = TRUE
    AND is_automated_comment = FALSE
    AND internal_notes.noteable_type = 'Issue'
    AND internal_notes.system = FALSE
    AND state != 'closed'
