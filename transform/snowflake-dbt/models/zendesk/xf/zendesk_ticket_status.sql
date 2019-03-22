--What is the breakdown for ticket severity?
WITH zendesk_tickets AS (
  SELECT *
  FROM {{ref('zendesk_tickets')}}
), zendesk_org AS(
  SELECT *
  FROM {{ref('zendesk_organizations')}}
)

SELECT  zendesk_tickets.priority as priority,
        zendesk_tickets.recipient as ticket_source,
        zendesk_org.market_segment as market,
        zendesk_tickets.status as ticket_status,
        zendesk_tickets.SATISFACTION_RATING_SCORE as satisfaction_rating,
        DATE_TRUNC('day', zendesk_tickets.created_at) as date_submitted,
        EXTRACT(month FROM zendesk_tickets.created_at) as month_submitted,
        EXTRACT(dow FROM zendesk_tickets.created_at) as dow_submitted,
        EXTRACT(hour FROM zendesk_tickets.created_at) as hour_submitted
FROM zendesk_tickets
JOIN zendesk_org
  ON zendesk_tickets.organization_id = zendesk_org.organization_id