{{ config(
    materialized='table',
    tags=["product", "customer_sentiment"]
) }}

{{ simple_cte([
    ('user_epic', 'rpt_user_request_crm_account_issue_epic'),
    ('internal_issues', 'internal_issues'),
    ('internal_notes', 'internal_notes')
    ])
}},

recent_activity AS (

  SELECT
    internal_issues.issue_id,
    internal_issues.issue_title,
    internal_issues.issue_description,
    internal_issues.issue_created_at,
    internal_issues.state,
    internal_issues.priority_tag,
    internal_issues.severity_tag,
    internal_issues.labels,
    internal_notes.note,
    user_epic.product_category,
    user_epic.product_group,
    user_epic.product_stage,
    IFF(LEFT(internal_notes.note, 3) = ':x:' 
        OR LEFT(internal_notes.note, 3) = '###' 
        OR LEFT(internal_notes.note, 4) = '<!--', TRUE, FALSE) 
      AS is_automated_comment,
    MAX(user_epic.sum_request_priority) 
      AS max_sum_request_priority,
    GREATEST(
      MAX(internal_issues.issue_created_at),
      MAX(internal_issues.issue_updated_at),
      MAX(internal_issues.issue_last_edited_at),
      MAX(internal_notes.note_created_at)
    ) AS most_recent_activity_at,
    -- Get activity metrics
    COUNT(DISTINCT internal_notes.note_id) 
      AS comment_count,
    COUNT(DISTINCT CASE WHEN internal_notes.created_at >= DATEADD(day, -60, CURRENT_DATE()) 
                         THEN internal_notes.note_id END) 
      AS recent_comments,
    -- Get customer impact
    COUNT(DISTINCT user_epic.dim_crm_account_id) 
      AS customer_count,
    SUM(user_epic.crm_account_arr) 
      AS total_arr_impact,
    -- Get health score distribution
    COUNT(DISTINCT CASE WHEN user_epic.crm_account_health_score_color = 'Red' 
                         THEN user_epic.dim_crm_account_id END) 
      AS red_customers,
    COUNT(DISTINCT CASE WHEN user_epic.crm_account_health_score_color = 'Yellow' 
                         THEN user_epic.dim_crm_account_id END) 
      AS yellow_customers
  FROM user_epic
  LEFT JOIN internal_issues
    ON user_epic.issue_id = internal_issues.issue_id
  LEFT JOIN internal_notes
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
  HAVING recent_comments > 0 
    OR issue_created_at >= DATEADD(day, -90, CURRENT_DATE())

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
    SNOWFLAKE.CORTEX.SENTIMENT(note) 
      AS comment_sentiment_rating,
    note,
    comment_count,
    recent_comments,
    customer_count,
    total_arr_impact,
    red_customers,
    yellow_customers,
    product_category,
    product_group,
    product_stage,
    max_sum_request_priority,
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
    END AS priority_score
  FROM recent_activity
  ORDER BY comment_sentiment_rating

)

{{ dbt_audit(
    cte_ref="final",
    created_by="@data_team",
    updated_by="@data_team",
    created_date="2024-02-25",
    updated_date="2024-02-25"
) }}