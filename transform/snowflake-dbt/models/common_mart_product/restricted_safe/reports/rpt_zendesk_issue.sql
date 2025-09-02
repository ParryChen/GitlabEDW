WITH zendesk_ticket_data AS (
-- Pulls Zendesk ticket data  
  SELECT
    *
  FROM
    PROD.COMMON.FCT_SUPPORT_TICKET AS FCT_SUPPORT_TICKETS
    LEFT JOIN PROD.COMMON.DIM_SUPPORT_TICKET AS DIM_SUPPORT_TICKETS
    USING (DIM_SUPPORT_TICKET_ID)
),


final AS (
  SELECT
    dim_support_ticket_id,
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
    zendesk_ticket_data 
  WHERE has_plan = 'true'
)


SELECT *
FROM final