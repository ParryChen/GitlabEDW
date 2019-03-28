WITH zendesk_tickets AS (

  SELECT *
  FROM {{ref('zendesk_tickets')}}
  WHERE NOT zendesk_tickets.satisfaction_rating_score = 'unoffered'


), zendesk_org AS(

  SELECT *
  FROM {{ref('zendesk_organizations')}}

)

SELECT  zendesk_org.organization_id                       AS organization_id,
        zendesk_org.market_segment                        AS market_segment,
        zendesk_tickets.priority                          AS priority,
        zendesk_tickets.recipient                         AS recipient,
        zendesk_tickets.status                            AS ticket_status,
        zendesk_tickets.satisfaction_rating_score         AS satisfaction_rating,
        DATE_TRUNC('day', zendesk_tickets.created_at)     AS date_submitted,
        EXTRACT(month FROM zendesk_tickets.created_at)    AS month_submitted,
        EXTRACT(dow FROM zendesk_tickets.created_at)      AS dayofweek_submitted,
        EXTRACT(hour FROM zendesk_tickets.created_at)     AS hour_submitted
FROM zendesk_tickets
JOIN zendesk_org
  ON zendesk_tickets.organization_id = zendesk_org.organization_id