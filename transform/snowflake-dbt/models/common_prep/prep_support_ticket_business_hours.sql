{{ simple_cte([
    ('ticket_base', 'prep_support_ticket_base'),
    ('timing_metrics', 'prep_support_ticket_timing_metrics'),
    ('reply_metrics', 'prep_support_ticket_reply_metrics'),
    ('assignment_metrics', 'prep_support_ticket_assignment_metrics')
]) }},

-- Base ticket data with all metrics
ticket_data AS (
  SELECT 
    ticket_base.dim_support_ticket_id,
    ticket_base.created_at,
    timing_metrics.time_to_first_resolution_minutes,
    timing_metrics.time_to_last_resolution_minutes,
    timing_metrics.time_to_resolve_minutes,
    timing_metrics.time_to_first_manual_resolution_minutes,
    timing_metrics.time_to_last_manual_resolution_minutes,
    timing_metrics.requester_wait_time_minutes,
    timing_metrics.on_hold_time_minutes,
    timing_metrics.agent_wait_time_minutes,
    reply_metrics.first_reply_time_minutes

  FROM ticket_base
  LEFT JOIN timing_metrics ON ticket_base.dim_support_ticket_id = timing_metrics.dim_support_ticket_id
  LEFT JOIN reply_metrics ON ticket_base.dim_support_ticket_id = reply_metrics.dim_support_ticket_id
  LEFT JOIN assignment_metrics ON ticket_base.dim_support_ticket_id = assignment_metrics.dim_support_ticket_id
),

-- Final results using hybrid approach for all metrics
final AS (
  SELECT
    td.dim_support_ticket_id,

    -- Calendar hour columns (pass-through)
    td.time_to_first_resolution_minutes,
    td.time_to_last_resolution_minutes,
    td.time_to_resolve_minutes,
    td.time_to_first_manual_resolution_minutes,
    td.time_to_last_manual_resolution_minutes,
    td.requester_wait_time_minutes,
    td.on_hold_time_minutes,
    td.agent_wait_time_minutes,
    td.first_reply_time_minutes,

    -- Business hour columns (using hybrid macro)
    {{ calculate_business_hours_from_calendar_metric('td.first_reply_time_minutes', 'td.created_at') }} as first_reply_time_minutes_business_hours,
    {{ calculate_business_hours_from_calendar_metric('td.time_to_first_resolution_minutes', 'td.created_at') }} as time_to_first_resolution_minutes_business_hours,
    {{ calculate_business_hours_from_calendar_metric('td.time_to_last_resolution_minutes', 'td.created_at') }} as time_to_last_resolution_minutes_business_hours,
    {{ calculate_business_hours_from_calendar_metric('td.time_to_resolve_minutes', 'td.created_at') }} as time_to_resolve_minutes_business_hours,
    {{ calculate_business_hours_from_calendar_metric('td.time_to_first_manual_resolution_minutes', 'td.created_at') }} as time_to_first_manual_resolution_minutes_business_hours,
    {{ calculate_business_hours_from_calendar_metric('td.time_to_last_manual_resolution_minutes', 'td.created_at') }} as time_to_last_manual_resolution_minutes_business_hours,
    {{ calculate_business_hours_from_calendar_metric('td.requester_wait_time_minutes', 'td.created_at') }} as requester_wait_time_minutes_business_hours,
    {{ calculate_business_hours_from_calendar_metric('td.agent_wait_time_minutes', 'td.created_at') }} as agent_wait_time_minutes_business_hours,
    {{ calculate_business_hours_from_calendar_metric('td.on_hold_time_minutes', 'td.created_at') }} as on_hold_time_minutes_business_hours

  FROM ticket_data td
)

SELECT * FROM final