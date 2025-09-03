with zendesk_data AS (
-- Pulls Zendesk ticket data  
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
    PROD.COMMON.FCT_SUPPORT_TICKET 
    LEFT JOIN PROD.COMMON.DIM_SUPPORT_TICKET 
    ON FCT_SUPPORT_TICKET.dim_support_ticket_id = DIM_SUPPORT_TICKETS.dim_support_ticket_id
  WHERE FCT_SUPPORT_TICKET.has_plan = 'true'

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

common_issue_data AS (

  SELECT 
    issue_id,
    issue_title,
    issue_url,
    issue_state,
    issue_type,
    severity,
    priority
  FROM PROD.COMMON.DIM_ISSUE

)
--

-- The SQL Melissa already uses as part of the process: ordering issues by ticket count, then using that issue ID to pull the respective issue data
SELECT
  tt.tag,
  COUNT(DISTINCT t.id) AS count,
  LISTAGG (t.id, ',') WITHIN GROUP (
    ORDER BY
      t.id
  ) AS ticket_ids
FROM
  ticket AS t
  INNER JOIN ticket_tag AS tt 
  ON t.id = tt.ticket_id
WHERE
  t.created_at BETWEEN $start_date
  AND $end_date
  AND (
    tt.tag ILIKE '%_mergerequests_%'
    OR tt.tag ILIKE '%_issues_%'
  )
  AND (
    tt.tag ILIKE '%gitlab-com%'
    OR tt.tag ILIKE '%gitlab-org%'
  )
GROUP BY
  tt.tag
ORDER BY
  count DESC