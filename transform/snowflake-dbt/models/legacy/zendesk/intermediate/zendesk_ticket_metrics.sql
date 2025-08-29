-- Updated zendesk_ticket_metrics.sql using fields from refactored fct_support_ticket
-- Column names match original legacy table format
-- Now properly references business hours vs calendar hours fields

{{ simple_cte([
    ('fct_support_ticket', 'fct_support_ticket')
]) }},

final AS (
    SELECT 
        -- Basic identifiers (matching legacy format)
        fct_support_ticket.dim_support_ticket_id AS ticket_id,
        fct_support_ticket.dim_support_ticket_id AS ticket_metrics_id, -- Using same ID for compatibility
        
        -- Timestamps (matching legacy format)
        fct_support_ticket.created_at,
        fct_support_ticket.updated_at,
        fct_support_ticket.solved_at,
        fct_support_ticket.initially_assigned_at AS initially_assigned_at,
        fct_support_ticket.assigned_at,
        fct_support_ticket.assignee_updated_at,
        fct_support_ticket.latest_comment_added_at,
        
        -- Agent wait time (now using proper business vs calendar hours fields)
        fct_support_ticket.agent_wait_time_minutes_business_hours::FLOAT AS agent_wait_time_in_minutes_business_hours,
        fct_support_ticket.agent_wait_time_minutes::FLOAT AS agent_wait_time_in_minutes_calendar_hours,
        
        -- Resolution time metrics (now using proper business vs calendar hours fields)
        fct_support_ticket.time_to_resolve_minutes_business_hours::FLOAT AS first_resolution_time_in_minutes_during_business_hours,
        fct_support_ticket.time_to_resolve_minutes::FLOAT AS first_resolution_time_in_minutes_during_calendar_hours,
        fct_support_ticket.time_to_resolve_minutes_business_hours::FLOAT AS full_resolution_time_in_minutes_during_business_hours,
        fct_support_ticket.time_to_resolve_minutes::FLOAT AS full_resolution_time_in_minutes_during_calendar_hours,
        
        -- On hold time (now using proper business vs calendar hours fields)
        fct_support_ticket.on_hold_time_minutes_business_hours::FLOAT AS on_hold_time_in_minutes_during_business_hours,
        fct_support_ticket.on_hold_time_minutes::FLOAT AS on_hold_time_in_minutes_during_calendar_hours,
        
        -- Reply time (now using proper business vs calendar hours fields)
        fct_support_ticket.first_reply_time_minutes_business_hours::FLOAT AS reply_time_in_minutes_during_business_hours,
        fct_support_ticket.first_reply_time_minutes::FLOAT AS reply_time_in_minutes_during_calendar_hours,
        
        -- Requester wait time (now using proper business vs calendar hours fields)
        fct_support_ticket.requester_wait_time_minutes_business_hours::FLOAT AS requester_wait_time_in_minutes_during_business_hours,
        fct_support_ticket.requester_wait_time_minutes::FLOAT AS requester_wait_time_in_minutes_during_calendar_hours,
        
        -- Count metrics
        fct_support_ticket.total_replies AS total_replies,
        fct_support_ticket.reopens AS reopens,
        fct_support_ticket.assignee_station_number AS assignee_station_number,
        fct_support_ticket.group_station_number AS group_station_number,
        
        -- SLA metrics (now using proper business vs calendar hours fields)
        fct_support_ticket.first_reply_time_minutes_business_hours::FLOAT AS sla_reply_time_business_hours,
        fct_support_ticket.first_reply_time_minutes::FLOAT AS sla_reply_time_calendar_hours
        
    FROM fct_support_ticket
)

SELECT *
FROM final