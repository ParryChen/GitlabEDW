{{ simple_cte([
    ('fct_support_ticket','fct_support_ticket'),
    ('dim_support_ticket','dim_support_ticket'),
    ('mart_user_request','mart_user_request'),
    ('rpt_user_request_issue_epic','rpt_user_request_issue_epic'),
    ('dim_issue','dim_issue'),
    ('dim_date','dim_date')
]) }},

zendesk_data AS (
-- Pulls Zendesk ticket data M: Changed the order here too to keep it consistent
  SELECT
      fct_support_ticket.dim_support_ticket_id,
      fct_support_ticket.has_plan,
      fct_support_ticket.created_at,
      fct_support_ticket.solved_at,
      date(fct_support_ticket.solved_at) as solved_at_date,
      date(fct_support_ticket.created_at) as created_at_date,
      fct_support_ticket.is_engineering_involved,
      fct_support_ticket.requester_wait_time_hours,
      (fct_support_ticket.time_to_last_resolution_minutes)/60 as time_to_last_resolution_hrs,--converting this field to hours*
      fct_support_ticket.customer_wait_time_ratio_last_resolution,
      dim_support_ticket.gitlab_issue_or_merge_request,
      dim_support_ticket.gitlab_issue as gitlab_issue_url
  FROM fct_support_ticket
  LEFT JOIN dim_support_ticket
    ON fct_support_ticket.dim_support_ticket_id = dim_support_ticket.dim_support_ticket_id
  WHERE fct_support_ticket.has_plan = 'true'
),

issue_data AS (
  SELECT
    mart_user_request.dim_ticket_id,
    mart_user_request.issue_id,
    mart_user_request.issue_epic_title,
    mart_user_request.issue_epic_url,
    mart_user_request.issue_status,
    mart_user_request.issue_epic_type,
    mart_user_request.milestone_title,
    mart_user_request.product_group,
    mart_user_request.product_stage,
    mart_user_request.product_category,
    rpt_user_request_issue_epic.zendesk_ticket_id_array,
    mart_user_request.upvote_count,
    dim_issue.severity,
    dim_issue.priority,
    mart_user_request.issue_epic_created_at,
    mart_user_request.issue_epic_closed_at
  FROM mart_user_request
  LEFT JOIN rpt_user_request_issue_epic
  ON mart_user_request.issue_id = rpt_user_request_issue_epic.issue_id 
  LEFT JOIN dim_issue
  ON rpt_user_request_issue_epic.issue_id = dim_issue.issue_id
  -- M: dim_issue seems to only display 'Has Plan' issues, the lineage is from prep_issue
),

joined AS (
  SELECT
    --zendesk fields M: Put the ticket fields first cause otherwise it's pretty empty 
    zendesk_data.dim_support_ticket_id,
    zendesk_data.has_plan,
    zendesk_data.created_at,
    zendesk_data.solved_at,
    zendesk_data.is_engineering_involved,
    zendesk_data.requester_wait_time_hours,
    zendesk_data.time_to_last_resolution_hrs,
    zendesk_data.customer_wait_time_ratio_last_resolution,
    zendesk_data.gitlab_issue_or_merge_request,
    zendesk_data.gitlab_issue_url,
    zendesk_data.solved_at_date,
    zendesk_data.created_at_date,
    
    -- rpt issue fields
    issue_data.dim_ticket_id,
    issue_data.issue_epic_title,
    issue_data.issue_epic_url,
    issue_data.issue_status,
    issue_data.issue_epic_type,
    issue_data.milestone_title,
    issue_data.product_group,
    issue_data.product_stage,
    issue_data.product_category,
    issue_data.zendesk_ticket_id_array,
    issue_data.upvote_count,
    issue_data.severity,
    issue_data.priority,
    issue_data.issue_epic_created_at,
    issue_data.issue_epic_closed_at,
    
    -- Add days open calculation
    CASE
      WHEN issue_data.issue_epic_closed_at IS NULL
        THEN DATEDIFF('day', issue_data.issue_epic_created_at, CURRENT_DATE())
      ELSE DATEDIFF('day', issue_data.issue_epic_created_at, issue_data.issue_epic_closed_at)
    END AS days_open

    
  FROM zendesk_data
  LEFT JOIN issue_data
    ON zendesk_data.dim_support_ticket_id = issue_data.dim_ticket_id 
  LEFT JOIN dim_date AS solved_dim_date
    ON zendesk_data.solved_at_date = solved_dim_date.date_actual
  LEFT JOIN dim_date AS created_dim_date
    ON zendesk_data.created_at_date = created_dim_date.date_actual
),

created_at_cte AS (
-- for a union later (need to unify around just one date) M: Changed the order here so we could see tickets first 
    SELECT
       -- zendesk fields first
       dim_support_ticket_id,
       has_plan,
       created_at,
       solved_at,
       is_engineering_involved,
       requester_wait_time_hours,
       time_to_last_resolution_hrs,
       customer_wait_time_ratio_last_resolution,
       gitlab_issue_or_merge_request,
       gitlab_issue_url,
       
       -- issue fields second
       dim_ticket_id,
       issue_epic_title,
       issue_epic_url,
       issue_status,
       issue_epic_type,
       milestone_title,
       product_group,
       product_stage,
       product_category,
       zendesk_ticket_id_array,
       upvote_count,
       severity,
       priority,
       issue_epic_created_at,
       issue_epic_closed_at,
       days_open,
       
       created_at_date AS actual_date,
       'created' AS row_type --adding to prevent duplicate ticket IDs when filtering, eg by MTTR*
FROM joined
),

solved_at_cte AS (
    SELECT 
       -- zendesk fields first M: Changed the order here so we could see tickets first
       dim_support_ticket_id,
       has_plan,
       created_at,
       solved_at,
       is_engineering_involved,
       requester_wait_time_hours,
       time_to_last_resolution_hrs,
       customer_wait_time_ratio_last_resolution,
       gitlab_issue_or_merge_request,
       gitlab_issue_url,
       
       -- issue fields second
       dim_ticket_id,
       issue_epic_title,
       issue_epic_url,
       issue_status,
       issue_epic_type,
       milestone_title,
       product_group,
       product_stage,
       product_category,
       zendesk_ticket_id_array,
       upvote_count,
       severity,
       priority,
       issue_epic_created_at,
       issue_epic_closed_at,
       days_open,
       
       solved_at_date AS actual_date,
       'solved' AS row_type --adding to prevent duplicate ticket IDs when filtering* 
    FROM joined
    WHERE solved_at_date IS NOT NULL
),

unioned AS (
-- This union creates one row for when the ticket was created, and another for when it was solved. This enables single pane of glass tableau reporting
    SELECT *
    FROM created_at_cte

    UNION ALL

    SELECT *
    FROM solved_at_cte
),

final as (
SELECT 
  unioned.*,
  -- Join with dim_date to get the proper week flags
  dim_date.first_day_of_week,
  dim_date.current_first_day_of_week,
  DATEADD('day', -1, dim_date.current_first_day_of_week) AS current_first_day_of_week_sunday,
  
  -- Use dim_date logic for this week flag (Sunday start)
  CASE
    WHEN current_first_day_of_week_sunday = dim_date.first_day_of_week THEN TRUE
    ELSE FALSE 
  END AS is_this_week,
  
  -- Use dim_date logic for last week flag (Sunday start)
  CASE
    WHEN DATEADD('day', -7, current_first_day_of_week_sunday) = dim_date.first_day_of_week THEN TRUE
    ELSE FALSE 
  END AS is_last_week,
  
  -- Use dim_date logic for week before last week flag (Sunday start, 2 weeks ago)
  CASE
    WHEN DATEADD('day', -14, current_first_day_of_week_sunday) = dim_date.first_day_of_week THEN TRUE
    ELSE FALSE 
  END AS is_week_before_last

FROM unioned
LEFT JOIN dim_date 
  ON unioned.actual_date = dim_date.date_actual
)

SELECT *
FROM final