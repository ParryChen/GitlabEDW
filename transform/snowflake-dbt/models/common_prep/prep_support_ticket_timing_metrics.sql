{{ simple_cte([
    ('ticket_field_history', 'prep_support_ticket_field_history'),
    ('ticket_base', 'prep_support_ticket_base')
]) }},

-- Updated to capture both first and last solved timestamps
solved_tickets AS (

  SELECT
    dim_support_ticket_id,
    MIN(CASE WHEN field_value = 'solved' THEN updated_at END) AS first_solved_at,
    MAX(CASE WHEN field_value = 'solved' THEN updated_at END) AS last_solved_at,
    -- Also capture last closed for potential future use
    MAX(CASE WHEN field_value = 'closed' THEN updated_at END) AS last_closed_at
  FROM ticket_field_history
  WHERE field_name = 'status'
    AND field_value IN ('solved', 'closed')
  GROUP BY 1

),

-- Calculate wait times: RWT and CWT  
ticket_status_transitions AS (

  -- Get all status transitions with their timestamps
  SELECT
    dim_support_ticket_id,
    field_value AS status,
    updated_at  AS status_start_time,
    -- Get the next status change time using LEAD function
    LEAD(updated_at) OVER (
      PARTITION BY dim_support_ticket_id
      ORDER BY updated_at
    )           AS status_end_time
  FROM ticket_field_history
  WHERE field_name = 'status'
    AND field_value IS NOT NULL

),

status_durations AS (

  -- Calculate time spent in each status
  SELECT
    ticket_status_transitions.dim_support_ticket_id,
    ticket_status_transitions.status,
    -- Use appropriate solved_at as end time if no next status change (for final status)
    COALESCE(
      ticket_status_transitions.status_end_time,
      -- Use last_solved_at for final resolution time (matching legacy logic)
      solved_tickets.last_solved_at,
      CURRENT_TIMESTAMP() -- For tickets still open
    ) AS status_end_time,

    -- Calculate duration in minutes
    DATEDIFF(
      'minute',
      ticket_status_transitions.status_start_time,
      status_end_time
    ) AS status_duration_minutes
  FROM ticket_status_transitions
  LEFT JOIN solved_tickets
    ON ticket_status_transitions.dim_support_ticket_id = solved_tickets.dim_support_ticket_id

),

ticket_wait_times AS (

  -- Calculate RWT and CWT for each ticket
  SELECT
    dim_support_ticket_id,

    -- Requester Wait Time (RWT)
    SUM(CASE
      WHEN LOWER(status) IN ('new', 'open', 'hold')
        THEN status_duration_minutes
      ELSE 0
    END) AS requester_wait_time_minutes,

    -- Customer Wait Time (CWT): Time in New and Open statuses only
    SUM(CASE
      WHEN LOWER(status) IN ('new', 'open')
        THEN status_duration_minutes
      ELSE 0
    END) AS customer_wait_time_minutes

  FROM status_durations
  GROUP BY dim_support_ticket_id

),

-- Calculate on-hold time
on_hold_times AS (
  SELECT
    dim_support_ticket_id,
    SUM(status_duration_minutes) AS on_hold_time_minutes
  FROM status_durations
  WHERE LOWER(status) = 'hold'
  GROUP BY dim_support_ticket_id
),

-- Calculate time to resolve with business logic adjustments
ticket_resolution_time AS (

  SELECT
    ticket_base.dim_support_ticket_id,
    ticket_base.created_at AS ticket_created_at,
    
    -- Provide both solved timestamps for comparison and flexibility
    solved_tickets.first_solved_at,
    solved_tickets.last_solved_at,
    solved_tickets.last_closed_at,
    DATEDIFF('minute', ticket_base.created_at, solved_tickets.first_solved_at) AS time_to_first_resolution_excluding_autosolve_minutes,
    DATEDIFF('minute', ticket_base.created_at, solved_tickets.last_solved_at) AS time_to_last_resolution_excluding_autosolve_minutes,

    -- Calculate resolution times for both first and last solved
    -- First resolved time (current new table logic)
    CASE
      -- skip_autosolve: no adjustment
      WHEN ARRAYS_OVERLAP(ticket_base.ticket_tags_array, ['skip_autosolve'::VARIANT])
        THEN DATEDIFF('minute', ticket_base.created_at, solved_tickets.first_solved_at)

      -- autosolve_ticket: subtract 168 hours (7 days), minimum 0
      WHEN ARRAYS_OVERLAP(ticket_base.ticket_tags_array, ['autosolve_ticket'::VARIANT])
        THEN GREATEST(0, DATEDIFF('minute', ticket_base.created_at, solved_tickets.first_solved_at) - (168 * 60))

      -- pending_followup_notification + ticket_autosolve: subtract 336 hours (14 days), minimum 0
      WHEN ARRAYS_OVERLAP(ticket_base.ticket_tags_array, ['pending_followup_notification'::VARIANT])
        AND ARRAYS_OVERLAP(ticket_base.ticket_tags_array, ['ticket_autosolve'::VARIANT])
        THEN GREATEST(0, DATEDIFF('minute', ticket_base.created_at, solved_tickets.first_solved_at) - (336 * 60))

      -- autosolve: subtract 480 hours (20 days), minimum 0
      WHEN ARRAYS_OVERLAP(ticket_base.ticket_tags_array, ['autosolve'::VARIANT])
        THEN GREATEST(0, DATEDIFF('minute', ticket_base.created_at, solved_tickets.first_solved_at) - (480 * 60))

      -- No adjustment
      ELSE DATEDIFF('minute', ticket_base.created_at, solved_tickets.first_solved_at)
    END AS time_to_first_resolution_minutes,

    -- Last resolved time (legacy table logic) 
    CASE
      -- skip_autosolve: no adjustment
      WHEN ARRAYS_OVERLAP(ticket_base.ticket_tags_array, ['skip_autosolve'::VARIANT])
        THEN DATEDIFF('minute', ticket_base.created_at, solved_tickets.last_solved_at)

      -- autosolve_ticket: subtract 168 hours (7 days), minimum 0
      WHEN ARRAYS_OVERLAP(ticket_base.ticket_tags_array, ['autosolve_ticket'::VARIANT])
        THEN GREATEST(0, DATEDIFF('minute', ticket_base.created_at, solved_tickets.last_solved_at) - (168 * 60))

      -- pending_followup_notification + ticket_autosolve: subtract 336 hours (14 days), minimum 0
      WHEN ARRAYS_OVERLAP(ticket_base.ticket_tags_array, ['pending_followup_notification'::VARIANT])
        AND ARRAYS_OVERLAP(ticket_base.ticket_tags_array, ['ticket_autosolve'::VARIANT])
        THEN GREATEST(0, DATEDIFF('minute', ticket_base.created_at, solved_tickets.last_solved_at) - (336 * 60))

      -- autosolve: subtract 480 hours (20 days), minimum 0
      WHEN ARRAYS_OVERLAP(ticket_base.ticket_tags_array, ['autosolve'::VARIANT])
        THEN GREATEST(0, DATEDIFF('minute', ticket_base.created_at, solved_tickets.last_solved_at) - (480 * 60))

      -- No adjustment
      ELSE DATEDIFF('minute', ticket_base.created_at, solved_tickets.last_solved_at)
    END AS time_to_last_resolution_minutes

  FROM ticket_base
  INNER JOIN solved_tickets
    ON ticket_base.dim_support_ticket_id = solved_tickets.dim_support_ticket_id

),

agent_wait_time_calculation AS (
  -- Calculate time spent in 'pending' status for each ticket
  SELECT
    dim_support_ticket_id,
    -- Sum all time spent in pending status across multiple pending periods
    SUM(status_duration_minutes) AS agent_wait_time_minutes
  FROM status_durations  
  WHERE LOWER(status) = 'pending'
  GROUP BY dim_support_ticket_id
),

-- Count reopens (transitions from solved/closed back to open/new)
reopens AS (
  SELECT
    dim_support_ticket_id,
    COUNT(*) AS reopen_count
  FROM (
    SELECT
      dim_support_ticket_id,
      status,
      status_start_time,
      LAG(status) OVER (
        PARTITION BY dim_support_ticket_id
        ORDER BY status_start_time
      ) AS previous_status
    FROM ticket_status_transitions
  ) AS status_with_previous
  WHERE status_with_previous.status IN ('new', 'open', 'pending')
    AND status_with_previous.previous_status IN ('solved', 'closed')
  GROUP BY dim_support_ticket_id
),

final AS (

  SELECT
    ticket_base.dim_support_ticket_id,

    -- Resolution information with business logic applied
    -- Provide both first and last solved timestamps
    ticket_resolution_time.first_solved_at,
    ticket_resolution_time.last_solved_at,
    ticket_resolution_time.last_closed_at,
    
    -- Default to first_solved_at for backward compatibility (current behavior)
    ticket_resolution_time.first_solved_at AS solved_at,
    
    -- Provide both resolution time calculations
    ticket_resolution_time.time_to_first_resolution_minutes,
    ticket_resolution_time.time_to_last_resolution_minutes,
    ticket_resolution_time.time_to_first_resolution_excluding_autosolve_minutes,
    ticket_resolution_time.time_to_last_resolution_excluding_autosolve_minutes,
    
    -- Default to first resolution for backward compatibility (current behavior)
    ticket_resolution_time.time_to_first_resolution_minutes AS time_to_resolve_minutes,
    ROUND(ticket_resolution_time.time_to_first_resolution_minutes / 60.0, 2) AS time_to_resolve_hours,

    -- Wait time calculations
    COALESCE(ticket_wait_times.requester_wait_time_minutes, 0)      AS requester_wait_time_minutes,
    ROUND(requester_wait_time_minutes / 60.0, 2)                    AS requester_wait_time_hours,
    COALESCE(ticket_wait_times.customer_wait_time_minutes, 0)       AS customer_wait_time_minutes,
    ROUND(customer_wait_time_minutes / 60.0, 2)                     AS customer_wait_time_hours,

    -- Agent wait time 
    COALESCE(agent_wait_time_calculation.agent_wait_time_minutes, 0) AS agent_wait_time_minutes,
    ROUND(COALESCE(agent_wait_time_calculation.agent_wait_time_minutes, 0) / 60.0, 2) AS agent_wait_time_hours,

    -- Customer Wait Time Ratio: CWT as percentage of TTR (time customer waits vs total resolution time)
    -- Using first resolution time for consistency with default behavior
    IFF(
      COALESCE(ticket_resolution_time.time_to_first_resolution_minutes, 0) > 0,
      ROUND(COALESCE(ticket_wait_times.customer_wait_time_minutes, 0)::FLOAT / ticket_resolution_time.time_to_first_resolution_minutes, 2),
      NULL
    )                                                               AS customer_wait_time_ratio,

    -- On-hold time
    COALESCE(on_hold_times.on_hold_time_minutes, 0)                 AS on_hold_time_minutes,

    -- Reopen count
    COALESCE(reopens.reopen_count, 0)                               AS reopens

  FROM ticket_base
  LEFT JOIN ticket_resolution_time
    ON ticket_base.dim_support_ticket_id = ticket_resolution_time.dim_support_ticket_id
  LEFT JOIN ticket_wait_times
    ON ticket_base.dim_support_ticket_id = ticket_wait_times.dim_support_ticket_id
  LEFT JOIN on_hold_times
    ON ticket_base.dim_support_ticket_id = on_hold_times.dim_support_ticket_id
  LEFT JOIN agent_wait_time_calculation
    ON ticket_base.dim_support_ticket_id = agent_wait_time_calculation.dim_support_ticket_id
  LEFT JOIN reopens
    ON ticket_base.dim_support_ticket_id = reopens.dim_support_ticket_id

)

SELECT *
FROM final