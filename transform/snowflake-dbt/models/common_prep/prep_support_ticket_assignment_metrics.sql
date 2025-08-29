{{ simple_cte([
    ('ticket_field_history', 'prep_support_ticket_field_history'),
    ('ticket_base', 'prep_support_ticket_base')
]) }},

-- Get assignment changes for calculating metrics
assignment_changes AS (
  SELECT
    dim_support_ticket_id,
    field_value::NUMBER AS assignee_id,
    updated_at          AS assigned_at,
    -- Get next assignment change
    LEAD(updated_at) OVER (
      PARTITION BY dim_support_ticket_id
      ORDER BY updated_at
    )                   AS next_assignment_change_at,
    -- Get previous assignment
    LAG(field_value::NUMBER) OVER (
      PARTITION BY dim_support_ticket_id
      ORDER BY updated_at
    )                   AS previous_assignee_id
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
    assigned_at,
    assignee_id AS latest_assignee_id
  FROM assignment_changes
  QUALIFY ROW_NUMBER() OVER (PARTITION BY dim_support_ticket_id ORDER BY assigned_at DESC) = 1
),

-- Calculate station counts (number of different assignees/groups)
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

final AS (

  SELECT
    ticket_base.dim_support_ticket_id,

    -- Assignment timestamps
    initial_assignments.initially_assigned_at,
    latest_assignments.assigned_at,
    latest_assignments.assigned_at                                        AS assignee_updated_at,  -- Approximation

    -- Station counts
    COALESCE(assignee_stations.assignee_station_count, 0)                 AS assignee_station_number,
    COALESCE(group_stations.group_station_count, 0)                       AS group_station_number

  FROM ticket_base
  LEFT JOIN initial_assignments
    ON ticket_base.dim_support_ticket_id = initial_assignments.dim_support_ticket_id
  LEFT JOIN latest_assignments
    ON ticket_base.dim_support_ticket_id = latest_assignments.dim_support_ticket_id
  LEFT JOIN assignee_stations
    ON ticket_base.dim_support_ticket_id = assignee_stations.dim_support_ticket_id
  LEFT JOIN group_stations
    ON ticket_base.dim_support_ticket_id = group_stations.dim_support_ticket_id

)

SELECT *
FROM final