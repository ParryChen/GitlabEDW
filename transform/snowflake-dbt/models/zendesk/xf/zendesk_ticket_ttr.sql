--What is the time to resolution for each ticket?
WITH zendesk_ticket_metrics AS (
  SELECT *
  FROM {{ref('zendesk_ticket_metrics')}}
), zendesk_tickets AS (
  SELECT *
  FROM {{ref('zendesk_tickets')}}
)

SELECT  zendesk_tickets.status                                                  AS status,
        zendesk_ticket_metrics.created_at                                       AS creation_date,
        zendesk_ticket_metrics.solved_at                                        AS solved_date,
        zendesk_ticket_metrics.replies                                          AS total_replies,
        zendesk_ticket_metrics.first_resolution_time_in_minutes_business_hours  AS first_resolution_bus_hours,
        zendesk_ticket_metrics.full_resolution_time_in_minutes_business_hours   AS final_resolution_bus_hours,
        final_resolution_bus - first_resolution_bus                             AS time_between_res_bus_hours,
        zendesk_ticket_metrics.FIRST_RESOLUTION_TIME_IN_MINUTES_calendar_hours  AS first_resolution_cal_hours,
        zendesk_ticket_metrics.FULL_RESOLUTION_TIME_IN_MINUTES_calendar_hours   AS final_resolution_cal_hours,
        final_resolution_cal - first_resolution_cal                             AS time_between_res_cal_hours
FROM zendesk_ticket_metrics
JOIN zendesk_tickets
  ON zendesk_ticket_metrics.ticket_id = zendesk_tickets.ticket_id
WHERE zendesk_tickets.status = 'closed'

first_resolution_time_in_minutes_business