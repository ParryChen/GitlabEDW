WITH zendesk_tickets AS (

  SELECT *
  FROM {{ref('zendesk_tickets')}}
  WHERE zendesk_tickets.status  = 'closed'

), zendesk_ticket_metrics AS (

  SELECT *
  FROM {{ref('zendesk_ticket_metrics')}}

), zendesk_organizations AS (

  SELECT *
  FROM {{ref('zendesk_organizations')}}

)



SELECT  zendesk_tickets.organization_id                                         AS organization_id,
        zendesk_organizations.sfdc_id                                           AS sfdc_id,
        zendesk_tickets.status                                                  AS status,
        zendesk_ticket_metrics.created_at                                       AS creation_date,
        zendesk_ticket_metrics.solved_at                                        AS solved_date,
        zendesk_ticket_metrics.replies                                          AS total_replies,
        zendesk_ticket_metrics.first_resolution_time_in_minutes_business_hours  AS first_resolution_bus_hours,
        zendesk_ticket_metrics.full_resolution_time_in_minutes_business_hours   AS final_resolution_bus_hours,
        final_resolution_bus_hours - first_resolution_bus_hours                 AS time_between_res_bus_hours,
        zendesk_ticket_metrics.first_resolution_time_in_minutes_calendar_hours  AS first_resolution_cal_hours,
        zendesk_ticket_metrics.full_resolution_time_in_minutes_calendar_hours   AS final_resolution_cal_hours,
        final_resolution_cal_hours - first_resolution_cal_hours                 AS time_between_res_cal_hours
FROM zendesk_tickets
INNER JOIN zendesk_ticket_metrics
  ON zendesk_ticket_metrics.ticket_id = zendesk_tickets.ticket_id
INNER JOIN zendesk_organizations                                                AS zendesk_organizations
  ON zendesk_organizations.organization_id = zendesk_tickets.organization_id

