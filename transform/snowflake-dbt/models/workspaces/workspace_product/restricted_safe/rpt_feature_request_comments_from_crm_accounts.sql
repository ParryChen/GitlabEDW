-- notes with sentiment ratings for crm customers only and remove automated comments
WITH recent_activity AS (
    SELECT
        internal_issues.issue_id,
        internal_issues.issue_title,
        internal_issues.issue_description,
        internal_issues.issue_created_at,
        internal_issues.state,
        internal_issues.priority_tag,
        internal_issues.severity_tag,
        internal_issues.labels,
        internal_notes.NOTE,
        user_epic.PRODUCT_CATEGORY,
        user_epic.PRODUCT_GROUP,
        user_epic.PRODUCT_STAGE,
        IFF(LEFT(internal_notes.note, 3) = ':x:' OR LEFT(internal_notes.note, 3) = '###' OR LEFT(internal_notes.note, 4) = '<!--', TRUE, FALSE) as is_automated_comment,
        MAX(user_epic.SUM_REQUEST_PRIORITY) AS max_sum_request_priority,
        GREATEST(
                MAX(internal_issues.issue_created_at),
                MAX(internal_issues.ISSUE_UPDATED_AT),
                MAX(internal_issues.ISSUE_LAST_EDITED_AT),
                MAX(internal_notes.NOTE_CREATED_AT)
        ) AS most_recent_activity_at,
        -- Get activity metrics
        COUNT(DISTINCT internal_notes.note_id) as comment_count,
        COUNT(DISTINCT CASE WHEN internal_notes.created_at >= DATEADD(day, -60, CURRENT_DATE()) THEN internal_notes.note_id END) as recent_comments,
        -- Get customer impact
        COUNT(DISTINCT user_epic.dim_crm_account_id) as customer_count,
        SUM(user_epic.crm_account_arr) as total_arr_impact,
        -- Get health score distribution
        COUNT(DISTINCT CASE WHEN user_epic.crm_account_health_score_color = 'Red' THEN user_epic.dim_crm_account_id END) as red_customers,
        COUNT(DISTINCT CASE WHEN user_epic.crm_account_health_score_color = 'Yellow' THEN user_epic.dim_crm_account_id END) as yellow_customers
    FROM PROD.restricted_safe_common_mart_product.rpt_user_request_crm_account_issue_epic user_epic
    LEFT JOIN PROD.WORKSPACE_ENGINEERING.internal_issues
    ON user_epic.issue_id = internal_issues.issue_id
    LEFT JOIN PROD.workspace_engineering.internal_notes
    ON internal_issues.issue_id = internal_notes.noteable_id
       AND internal_notes.noteable_type = 'Issue'
       AND internal_notes.system = FALSE
    WHERE internal_issues.is_part_of_product = TRUE
      AND (
        internal_notes.created_at >= DATEADD(day, -60, CURRENT_DATE())
            OR internal_issues.issue_created_at >= DATEADD(day, -60, CURRENT_DATE())
        )
      AND note IS NOT NULL
      AND state != 'closed'
      AND is_automated_comment = FALSE
    GROUP BY 1,2,3,4,5,6,7,8,9,10,11,12
    HAVING recent_comments > 0 OR issue_created_at >= DATEADD(day, -90, CURRENT_DATE())
),


final AS (
         SELECT
             issue_id,
             issue_title,
             issue_description,
             issue_created_at,
             state,
             priority_tag,
             severity_tag,
             labels,
             SNOWFLAKE.CORTEX.SENTIMENT(NOTE) as comment_sentiment_rating,
             NOTE,
             comment_count,
             recent_comments,
             customer_count,
             total_arr_impact,
             red_customers,
             yellow_customers,
             product_category,
             product_group,
             product_stage,
             max_SUM_REQUEST_PRIORITY,
             most_recent_activity_at,
             -- Calculate priority score
             (customer_count * 10) +
             (recent_comments * 5) +
             CASE WHEN red_customers > 0 THEN 20 ELSE 0 END +
             CASE WHEN yellow_customers > 0 THEN 10 ELSE 0 END +
             CASE
                 WHEN priority_tag = 'high' THEN 15
                 WHEN priority_tag = 'medium' THEN 10
                 ELSE 0
                 END as priority_score
         FROM recent_activity
     )

SELECT *
FROM final
ORDER BY comment_sentiment_rating
