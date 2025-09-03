with common_issue_data AS (

  SELECT 
    issue_id,
    issue_title,
    issue_url,
    issue_state,
    issue_type,
    severity,
    priority
  FROM PROD.COMMON.DIM_ISSUE

),

rpt_issue_data AS (

  SELECT 
    issue_id,
    issue_epic_title,
    issue_epic_url,
    issue_status,
    issue_epic_type,
    milestone_title,
    product_group,
    product_stage,
    product_category,
    zendesk_ticket_id_array,
    upvote_count
  FROM PROD.RESTRICTED_SAFE_COMMON_MART_PRODUCT.RPT_USER_REQUEST_ISSUE_EPIC

),

zendesk_data AS (
-- Pulls Zendesk ticket data  
  SELECT
      FCT_SUPPORT_TICKET.dim_support_ticket_id,
      has_plan,
      created_at,
      solved_at,
      is_engineering_involved,
      requester_wait_time_hours,
      time_to_resolve_hours,
      customer_wait_time_ratio,
      gitlab_issue_or_merge_request, 
      gitlab_issue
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
    zendesk_data.gitlab_issue -- A: If this is the same as the issue ID, we don't need this field. 
    -- dim date fields
    --solved_dim_date.......
  FROM common_issue_data -- A: should this be our LEFT most table or will there be tickets without issues that we want to know about?
  LEFT JOIN rpt_issue_data
    ON common_issue_data.issue_id = rpt_issue_data.issue_id
  LEFT JOIN zendesk_data
    ON common_issue_data.issue_id = zendesk_data.gitlab_issue -- A: need to check this join. Is gitlab_issue the issue_id?
  LEFT JOIN prod.common.dim_date AS solved_dim_date
    ON DATE(zendesk_data.solved_at) = solved_dim_date.date_actual
  LEFT JOIN prod.common_dim_date AS created_dim_date
    ON DATE(zendesk_data.created_at) = created_dim_date.date_actual

)

SELECT *
FROM final
