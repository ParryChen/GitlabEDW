{{ config(schema='analytics') }}

WITH zendesk_tickets AS (

  SELECT ticket_id,
         organization_id,
         assignee_id,
         ticket_status,
         ticket_priority,
         ticket_recipient,
         satisfaction_rating_score
  FROM {{ref('zendesk_tickets')}}
  WHERE zendesk_tickets.ticket_status  = 'closed'
  AND zendesk_tickets.ticket_priority IS NOT NULL

), zendesk_ticket_metrics AS (

  SELECT *
  FROM {{ref('zendesk_ticket_metrics')}}
  --WHERE NOT reply_time_in_minutes_during_calendar_hours = 'null'


), zendesk_organizations AS (

  SELECT organization_id,
         name,
         arr,
         organization_market_segment,
         sfdc_id
  FROM {{ref('zendesk_organizations')}}

)



SELECT zendesk_tickets.ticket_id,
       zendesk_tickets.organization_id,
       zendesk_tickets.ticket_status,
       zendesk_tickets.ticket_priority,
       zendesk_tickets.ticket_recipient,
       zendesk_tickets.satisfaction_rating_score,
       zendesk_ticket_metrics.first_resolution_time_in_minutes_during_calendar_hours,
       zendesk_ticket_metrics.full_resolution_time_in_minutes_during_calendar_hours,
       zendesk_ticket_metrics.reopens,
       zendesk_ticket_metrics.total_replies,
       zendesk_ticket_metrics.reply_time_in_minutes_during_calendar_hours,
       zendesk_ticket_metrics.creation_date,
       zendesk_organizations.arr,
       zendesk_organizations.sfdc_id,
  COALESCE(reply_time_in_minutes_during_calendar_hours, first_resolution_time_in_minutes_during_calendar_hours, full_resolution_time_in_minutes_during_calendar_hours ) AS first_reply_time,
  EXTRACT(dow FROM creation_date)                                                                               AS day_of_week_submitted,
  EXTRACT(hour FROM creation_date)                                                                              AS hour_submitted,
  DATE_TRUNC('day', DATEADD(day, 1, creation_date))                                                             AS day_end,
  DATEDIFF(mins, creation_date, day_end)                                                                        AS minutes_before_day_end,
  CASE
    WHEN first_reply_time <= 30 
        AND ticket_priority = 'urgent' THEN 'Met'
    WHEN first_reply_time <= 240 
        AND ticket_priority = 'high'  THEN 'Met'
    WHEN ticket_priority = 'high' AND day_of_week_submitted = 5 
        AND hour_submitted > 20
        AND first_reply_time <= minutes_before_day_end + 2880 + (240 - minutes_before_day_end)
        THEN 'Met'
    WHEN ticket_priority = 'high' AND day_of_week_submitted = 6 OR day_of_week_submitted = 7 AND first_reply_time <= 2880 + (240 - minutes_before_day_end)
        THEN 'Met'
    WHEN first_reply_time <= 480 
        AND ticket_priority = 'normal' THEN 'Met'
    WHEN ticket_priority = 'normal' AND day_of_week_submitted = 5 AND hour_submitted > 16
        AND first_reply_time <= minutes_before_day_end + 2880 + (480 - minutes_before_day_end)
        THEN 'Met'
    WHEN ticket_priority = 'normal' AND day_of_week_submitted = 6 OR day_of_week_submitted = 7 AND first_reply_time <= 2880 + (480 - minutes_before_day_end)
        THEN 'Met'
    WHEN first_reply_time <= 1440 AND ticket_priority = 'low' THEN 'Met'
    WHEN ticket_priority = 'low' AND day_of_week_submitted = 5 AND hour_submitted > 0
        AND first_reply_time <= minutes_before_day_end + 2880 + (1440 - minutes_before_day_end)
        THEN 'Met'
    WHEN ticket_priority = 'low' AND day_of_week_submitted = 6 OR day_of_week_submitted = 7 AND first_reply_time <= 2880 + (1440 - minutes_before_day_end)
        THEN 'Met'
    ELSE NULL
    END                                                                                                           AS sla_status
FROM zendesk_tickets
INNER JOIN zendesk_ticket_metrics
  ON zendesk_ticket_metrics.ticket_id = zendesk_tickets.ticket_id
INNER JOIN zendesk_organizations
  ON zendesk_organizations.organization_id = zendesk_tickets.organization_id
