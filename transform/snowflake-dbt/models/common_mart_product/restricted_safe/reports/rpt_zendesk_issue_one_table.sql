with common_issue_data AS (

  SELECT 
    DIM_ISSUE.issue_id,
    DIM_ISSUE.issue_title,
    DIM_ISSUE.issue_url,
    DIM_ISSUE.issue_state,
    DIM_ISSUE.issue_type,
    DIM_ISSUE.severity,
    DIM_ISSUE.priority
  FROM PROD.COMMON.DIM_ISSUE

),

rpt_issue_data AS (

  SELECT 
    RESTRICTED_SAFE_COMMON_MART_PRODUCT.issue_id,
    RESTRICTED_SAFE_COMMON_MART_PRODUCT.issue_epic_title,
    RESTRICTED_SAFE_COMMON_MART_PRODUCT.issue_epic_url,
    RESTRICTED_SAFE_COMMON_MART_PRODUCT.issue_status,
    RESTRICTED_SAFE_COMMON_MART_PRODUCT.issue_epic_type,
    RESTRICTED_SAFE_COMMON_MART_PRODUCT.milestone_title,
    RESTRICTED_SAFE_COMMON_MART_PRODUCT.product_group,
    RESTRICTED_SAFE_COMMON_MART_PRODUCT.product_stage,
    RESTRICTED_SAFE_COMMON_MART_PRODUCT.product_category,
    RESTRICTED_SAFE_COMMON_MART_PRODUCT.zendesk_ticket_id_array,
    RESTRICTED_SAFE_COMMON_MART_PRODUCT.upvote_count,
    -- add URL of the issue
  FROM PROD.RESTRICTED_SAFE_COMMON_MART_PRODUCT.RPT_USER_REQUEST_ISSUE_EPIC
  -- M: Try out joining this with the above. Reminder you need to update the final CTE to point to only one issue data cte

),

zendesk_data AS (
-- Pulls Zendesk ticket data  
  SELECT
      FCT_SUPPORT_TICKET.dim_support_ticket_id,
      FCT_SUPPORT_TICKET.has_plan,
      FCT_SUPPORT_TICKET.created_at,
      FCT_SUPPORT_TICKET.solved_at,
      DATE(FCT_SUPPORT_TICKET.solved_at) AS solved_at_date,
      DATE(FCT_SUPPORT_TICKET.created_at) AS created_at_date
      FCT_SUPPORT_TICKET.is_engineering_involved,
      FCT_SUPPORT_TICKET.requester_wait_time_hours,
      FCT_SUPPORT_TICKET.time_to_resolve_hours,
      FCT_SUPPORT_TICKET.customer_wait_time_ratio,
      FCT_SUPPORT_TICKET.gitlab_issue_or_merge_request, 
      FCT_SUPPORT_TICKET.gitlab_issue -- M: make sure the format of this matches the gitlab issue one. If a " needs to be cleaned out, do that tranformation here. (Duo can help), 
      -- might help to alias to gitlab_issue_url 
  FROM
    PROD.COMMON.FCT_SUPPORT_TICKET 
    LEFT JOIN PROD.COMMON.DIM_SUPPORT_TICKET 
    ON FCT_SUPPORT_TICKET.dim_support_ticket_id = DIM_SUPPORT_TICKET.dim_support_ticket_id
  WHERE FCT_SUPPORT_TICKET.has_plan = 'true'

),

final AS (

  SELECT 
    common_issue_data.issue_id,
    common_issue_data.issue_title,
    common_issue_data.issue_url,
    common_issue_data.issue_state,
    common_issue_data.issue_type,
    common_issue_data.severity,
    common_issue_data.priority,
    -- rpt table fields
    rpt_issue_data.issue_epic_title,
    rpt_issue_data.issue_epic_url,
    rpt_issue_data.issue_status,
    rpt_issue_data.issue_epic_type,
    rpt_issue_data.milestone_title,
    rpt_issue_data.product_group,
    rpt_issue_data.product_stage,
    rpt_issue_data.product_category,
    rpt_issue_data.zendesk_ticket_id_array,
    rpt_issue_data.upvote_count,
    -- zendesk fields
    zendesk_data.dim_support_ticket_id,
    zendesk_data.has_plan,
    zendesk_data.created_at,
    zendesk_data.solved_at,
    zendesk_data.is_engineering_involved,
    zendesk_data.requester_wait_time_hours,
    zendesk_data.time_to_resolve_hours,
    zendesk_data.customer_wait_time_ratio,
    zendesk_data.gitlab_issue_or_merge_request, 
    zendesk_data.gitlab_issue, -- A: If this is the same as the issue ID, we don't need this field. M: This is the URL, not the issue ID
    zendesk_data.solved_at_date,
    zendesk_data.created_at_date
    -- M: add any fields from the V3 that are needed for filtering in Tableau (like tags) remember to add comma to line above when adding new columns
    -- flags usually start with `is` `is_solved_last_week`
  FROM zendesk_data 
  LEFT JOIN common_issue_data
    ON zendesk_data.gitlab_issue = common_issue_data.issue_id -- M: switch with the URL field
  LEFT JOIN rpt_issue_data
    ON common_issue_data.issue_id = rpt_issue_data.issue_id
  LEFT JOIN prod.common.dim_date AS solved_dim_date
    ON solved_at_date = solved_dim_date.date_actual
  LEFT JOIN prod.common.dim_date AS created_dim_date
    ON created_at_date = created_dim_date.date_actual

)

SELECT *
FROM final 

