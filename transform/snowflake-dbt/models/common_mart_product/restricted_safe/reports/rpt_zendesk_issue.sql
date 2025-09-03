WITH zendesk_ticket_data AS (
-- Pulls Zendesk ticket data  
  SELECT
    -- * -- A: Removing * - we can just call the columns we want right in this CTE!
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
  FROM PROD.COMMON.FCT_SUPPORT_TICKET -- AS FCT_SUPPORT_TICKETS (A: I commented this out. Since you are not renaming it, you do not need to put AS NAME!)
  LEFT JOIN PROD.COMMON.DIM_SUPPORT_TICKET -- AS DIM_SUPPORT_TICKETS (A: commented out as we generally only alias a table to make the name shorter, like `AS dim`)
    -- A: switched USING to specific join
    ON FCT_SUPPORT_TICKET.dim_support_ticket_id = DIM_SUPPORT_TICKETS.dim_support_ticket_id
    -- USING (DIM_SUPPORT_TICKET_ID) --A: this was here before
  WHERE FCT_SUPPORT_TICKET.has_plan = 'true' --A: Added fully qualified filter in join CTE
)


-- A: Commenting out as we do not need it for this query! 
-- final AS (
--   SELECT
--     dim_support_ticket_id,
--     has_plan,
--     created_at,
--     solved_at,
--     is_engineering_involved,
--     requester_wait_time_hours,
--     time_to_resolve_hours,
--     customer_wait_time_ratio,
--     gitlab_issue_or_merge_request, 
--     gitlab_issue
--   FROM
--     zendesk_ticket_data 
--   WHERE has_plan = 'true'
-- )


SELECT *
FROM zendesk_ticket_data
-- A: We don't need a CTE in this query but it's good you are learning :) 
-- In SQL, we write all of our comments using the -- method. 
-- When you see /* that is usually coming from someone who mainly codes in another language like Python