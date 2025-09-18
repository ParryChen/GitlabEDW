--Building a query to help pull tags and their corresponding ticket data > starting in SQL Format first to enable testing

WITH tag_data AS (
  SELECT
    ticket_tag.tag,
    ticket_tag.ticket_id
  FROM
    raw.zendesk_fivetran.ticket_tag
  WHERE --filtering to docs & hb tags only 
  ticket_tag.tag ILIKE '%doc&'
  OR ticket_tag.tag ILIKE '%hb%'
),


ticket_data AS (
  SELECT 
    fct_support_ticket.dim_support_ticket_id,
    fct_support_ticket.customer_wait_time_ratio_last_resolution,
    fct_support_ticket.requester_wait_time_hours, 
    fct_support_ticket.satisfaction_rating_score,
    dim_support_ticket.ticket_status,
    dim_support_ticket.ticket_tags,
    fct_support_ticket.created_at,
    fct_support_ticket.solved_at
  FROM
    prod.common.fct_support_ticket
  LEFT JOIN prod.common.dim_support_ticket
    ON fct_support_ticket.dim_support_ticket_id = dim_support_ticket.dim_support_ticket_id
),

joined AS (
  SELECT
   -- tag data
    tag,
    
    -- ticket data
    dim_support_ticket_id,--M: will convert to ticket id array 
    customer_wait_time_ratio_last_resolution,
    requester_wait_time_hours,
    satisfaction_rating_score,
    ticket_status,
    ticket_tags,
    created_at,
    solved_at,
   
  FROM ticket_data
  LEFT JOIN tag_data 
    ON ticket_data.dim_support_ticket_id = tag_data.ticket_id
)
SELECT * 
FROM joined;