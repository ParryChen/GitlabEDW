{{config({
    "schema": "legacy"
  })
}}

-- Migrated zendesk_ticket_metrics.sql using new Fivetran-powered models
-- This model calculates various ticket metrics using the new data structure

{{ simple_cte([
    ('fct_support_ticket', 'fct_support_ticket'),
    ('ticket_comments', 'prep_support_ticket_comment'),
    ('ticket_field_history', 'prep_support_ticket_field_history'),
    ('dim_support_user', 'dim_support_user')
]) }},

-- Get status change events for calculating time spent in different states
status_changes AS (
    SELECT 
        dim_support_ticket_id,
        field_value AS status,
        previous_field_value AS previous_status,
        updated_at AS status_changed_at,
        previous_field_updated_at AS previous_status_changed_at,
        -- Get the next status change time using LEAD
        LEAD(updated_at) OVER (
            PARTITION BY dim_support_ticket_id 
            ORDER BY updated_at
        ) AS next_status_change_at
    FROM ticket_field_history
    WHERE field_name = 'status'
        AND field_value IS NOT NULL
),

-- Calculate time spent in each status
status_durations AS (
    SELECT 
        status_changes.dim_support_ticket_id,
        status_changes.status,
        status_changes.status_changed_at,
        -- Use solved_at from fct_support_ticket as end time for final status if no next change
        COALESCE(
            status_changes.next_status_change_at,
            fct_support_ticket.solved_at,
            CURRENT_TIMESTAMP() -- For tickets still in progress
        ) AS status_end_time,
        -- Calculate duration in minutes
        DATEDIFF('minute', 
            status_changes.status_changed_at,
            status_end_time
        ) AS status_duration_minutes
    FROM status_changes
    LEFT JOIN fct_support_ticket 
        ON status_changes.dim_support_ticket_id = fct_support_ticket.dim_support_ticket_id
),

-- Get assignment changes for calculating agent wait time
assignment_changes AS (
    SELECT 
        dim_support_ticket_id,
        field_value::NUMBER AS assignee_id,
        updated_at AS assigned_at,
        -- Get next assignment change
        LEAD(updated_at) OVER (
            PARTITION BY dim_support_ticket_id 
            ORDER BY updated_at
        ) AS next_assignment_change_at
    FROM ticket_field_history
    WHERE field_name = 'assignee_id'
        AND field_value IS NOT NULL
),

-- Calculate initial assignment time
initial_assignments AS (
    SELECT 
        dim_support_ticket_id,
        MIN(assigned_at) AS initially_assigned_at
    FROM assignment_changes
    GROUP BY dim_support_ticket_id
),

-- Calculate most recent assignment time
latest_assignments AS (
    SELECT 
        dim_support_ticket_id,
        MAX(assigned_at) AS assigned_at
    FROM assignment_changes
    GROUP BY dim_support_ticket_id
),

-- Count reopens (transitions from solved/closed back to open/new)
reopens AS (
    SELECT 
        dim_support_ticket_id,
        COUNT(*) AS reopen_count
    FROM status_changes
    WHERE previous_status IN ('solved', 'closed')
        AND status IN ('new', 'open', 'pending')
    GROUP BY dim_support_ticket_id
),

-- Calculate agent wait time (time between assignment and first public reply by agent)
agent_wait_times AS (
    SELECT 
        fct_support_ticket.dim_support_ticket_id,
        -- Agent wait time is from assignment to first reply (already calculated in fct_support_ticket)
        -- For now, we'll approximate this as the difference between first_reply_time and assignment
        COALESCE(
            DATEDIFF('minute', 
                COALESCE(initial_assignments.initially_assigned_at, fct_support_ticket.created_at),
                fct_support_ticket.first_reply_at
            ), 0
        ) AS agent_wait_time_minutes
    FROM fct_support_ticket
    LEFT JOIN initial_assignments 
        ON fct_support_ticket.dim_support_ticket_id = initial_assignments.dim_support_ticket_id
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

-- Calculate reply time (time from ticket creation to first reply)
-- This is already calculated in fct_support_ticket as first_reply_time_minutes

-- Calculate resolution times
first_resolution_times AS (
    SELECT 
        dim_support_ticket_id,
        MIN(status_changed_at) AS first_resolved_at
    FROM status_changes
    WHERE status IN ('solved', 'closed')
    GROUP BY dim_support_ticket_id
),

-- Calculate total number of public replies from agents
-- Enhanced to better identify agent replies based on the logic from prep_support_ticket.sql
agent_replies AS (
    SELECT 
        ticket_comments.dim_support_ticket_id,
        COUNT(*) AS total_agent_replies
    FROM ticket_comments
    LEFT JOIN dim_support_user
        ON ticket_comments.dim_support_user_id = dim_support_user.dim_support_user_id
    INNER JOIN fct_support_ticket 
        ON ticket_comments.dim_support_ticket_id = fct_support_ticket.dim_support_ticket_id
    WHERE ticket_comments.is_public = TRUE
        AND ticket_comments.created_at > fct_support_ticket.created_at  -- After ticket creation
        -- Enhanced agent identification logic based on prep_support_ticket.sql
        AND (
            -- GitLab Support Organization users (organization_id = 28655938)
            dim_support_user.dim_support_organization_id = 28655938
            -- Ticket assignee
            OR ticket_comments.dim_support_user_id = fct_support_ticket.assignee_id
            -- Web channel responses from non-requesters (likely agents)
            OR (ticket_comments.comment_submission_channel = 'web' 
                AND ticket_comments.dim_support_user_id != fct_support_ticket.requester_id)
        )
    GROUP BY ticket_comments.dim_support_ticket_id
),

-- Get latest comment timestamps
latest_comments AS (
    SELECT 
        dim_support_ticket_id,
        MAX(created_at) AS latest_comment_added_at
    FROM ticket_comments
    WHERE is_public = TRUE
    GROUP BY dim_support_ticket_id
),

-- Calculate assignee/group stations (number of different assignees/groups)
assignee_stations AS (
    SELECT 
        dim_support_ticket_id,
        COUNT(DISTINCT field_value::NUMBER) AS assignee_station_count
    FROM ticket_field_history
    WHERE field_name = 'assignee_id'
        AND field_value IS NOT NULL
    GROUP BY dim_support_ticket_id
),

group_stations AS (
    SELECT 
        dim_support_ticket_id,
        COUNT(DISTINCT field_value::NUMBER) AS group_station_count
    FROM ticket_field_history
    WHERE field_name = 'group_id'
        AND field_value IS NOT NULL
    GROUP BY dim_support_ticket_id
),

-- Main calculation
final AS (
    SELECT 
        -- Basic identifiers
        fct_support_ticket.dim_support_ticket_id AS ticket_id,
        fct_support_ticket.dim_support_ticket_id AS ticket_metrics_id, -- Using same ID for compatibility
        
        -- Timestamps
        fct_support_ticket.created_at,
        fct_support_ticket.updated_at,
        fct_support_ticket.solved_at,
        initial_assignments.initially_assigned_at,
        latest_assignments.assigned_at,
        latest_assignments.assigned_at AS assignee_updated_at, -- Approximation
        latest_comments.latest_comment_added_at,
        
        -- Time-based metrics (calendar hours only as requested)
        COALESCE(agent_wait_times.agent_wait_time_minutes, 0)::FLOAT AS agent_wait_time_in_minutes_calendar_hours,
        
        -- First resolution time (time from creation to first solved/closed)
        COALESCE(
            DATEDIFF('minute', fct_support_ticket.created_at, first_resolution_times.first_resolved_at), 
            fct_support_ticket.time_to_resolve_minutes
        )::FLOAT AS first_resolution_time_in_minutes_during_calendar_hours,
        
        -- Full resolution time (same as first for now, could be enhanced to handle reopens)
        COALESCE(
            DATEDIFF('minute', fct_support_ticket.created_at, first_resolution_times.first_resolved_at), 
            fct_support_ticket.time_to_resolve_minutes
        )::FLOAT AS full_resolution_time_in_minutes_during_calendar_hours,
        
        -- On hold time
        COALESCE(on_hold_times.on_hold_time_minutes, 0)::FLOAT AS on_hold_time_in_minutes_during_calendar_hours,
        
        -- Reply time (first reply from agent)
        fct_support_ticket.first_reply_time_minutes::FLOAT AS reply_time_in_minutes_during_calendar_hours,
        
        -- Requester wait time (already calculated in new model)
        fct_support_ticket.requester_wait_time_minutes::FLOAT AS requester_wait_time_in_minutes_during_calendar_hours,
        
        -- Count metrics
        COALESCE(agent_replies.total_agent_replies, 0) AS total_replies,
        COALESCE(reopens.reopen_count, 0) AS reopens,
        COALESCE(assignee_stations.assignee_station_count, 0) AS assignee_station_number,
        COALESCE(group_stations.group_station_count, 0) AS group_station_number,
        
        -- SLA metrics (from existing calculations, converted to minutes for compatibility)
        (fct_support_ticket.first_reply_time_minutes)::FLOAT AS sla_reply_time_calendar_hours,
        NULL::FLOAT AS sla_reply_time_business_hours -- Not calculated in this version
        
    FROM fct_support_ticket
    LEFT JOIN initial_assignments 
        ON fct_support_ticket.dim_support_ticket_id = initial_assignments.dim_support_ticket_id
    LEFT JOIN latest_assignments 
        ON fct_support_ticket.dim_support_ticket_id = latest_assignments.dim_support_ticket_id
    LEFT JOIN agent_wait_times 
        ON fct_support_ticket.dim_support_ticket_id = agent_wait_times.dim_support_ticket_id
    LEFT JOIN on_hold_times 
        ON fct_support_ticket.dim_support_ticket_id = on_hold_times.dim_support_ticket_id
    LEFT JOIN first_resolution_times 
        ON fct_support_ticket.dim_support_ticket_id = first_resolution_times.dim_support_ticket_id
    LEFT JOIN agent_replies 
        ON fct_support_ticket.dim_support_ticket_id = agent_replies.dim_support_ticket_id
    LEFT JOIN latest_comments 
        ON fct_support_ticket.dim_support_ticket_id = latest_comments.dim_support_ticket_id
    LEFT JOIN reopens 
        ON fct_support_ticket.dim_support_ticket_id = reopens.dim_support_ticket_id
    LEFT JOIN assignee_stations 
        ON fct_support_ticket.dim_support_ticket_id = assignee_stations.dim_support_ticket_id
    LEFT JOIN group_stations 
        ON fct_support_ticket.dim_support_ticket_id = group_stations.dim_support_ticket_id
)

SELECT *
FROM final