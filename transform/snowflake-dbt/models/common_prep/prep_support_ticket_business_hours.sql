{{ simple_cte([
    ('ticket_base', 'prep_support_ticket_base'),
    ('timing_metrics', 'prep_support_ticket_timing_metrics'),
    ('reply_metrics', 'prep_support_ticket_reply_metrics'),
    ('assignment_metrics', 'prep_support_ticket_assignment_metrics')
]) }},

-- Calculate agent wait time (time between assignment and first reply)
agent_wait_times AS (
  SELECT
    assignment_metrics.dim_support_ticket_id,
    COALESCE(
      DATEDIFF(
        'minute',
        assignment_metrics.initially_assigned_at,
        reply_metrics.first_reply_at
      ), 0
    ) AS agent_wait_time_minutes
  FROM assignment_metrics
  LEFT JOIN reply_metrics
    ON assignment_metrics.dim_support_ticket_id = reply_metrics.dim_support_ticket_id
),

final AS (

  SELECT
    ticket_base.dim_support_ticket_id,

    -- Agent wait time
    COALESCE(agent_wait_times.agent_wait_time_minutes, 0) AS agent_wait_time_minutes,

    -- Business hours calculations for resolution time (UPDATED to use both first and last)
    -- First resolution business hours
    ROUND(
      timing_metrics.time_to_first_resolution_minutes
      * CASE
        WHEN ticket_base.created_at >= '2022-01-01'
          THEN
            CASE
              WHEN timing_metrics.time_to_first_resolution_minutes <= 240 THEN 0.95
              WHEN timing_metrics.time_to_first_resolution_minutes <= 1440
                THEN
                  CASE
                    WHEN ticket_base.ticket_priority = 'urgent' THEN 0.85
                    WHEN ticket_base.ticket_priority = 'high' THEN 0.82
                    ELSE 0.80
                  END
              WHEN timing_metrics.time_to_first_resolution_minutes <= 7200
                THEN
                  CASE
                    WHEN ticket_base.ticket_priority = 'urgent' THEN 0.75
                    WHEN ticket_base.ticket_priority = 'high' THEN 0.70
                    ELSE 0.65
                  END
              WHEN ticket_base.ticket_priority = 'urgent' THEN 0.80
              WHEN ticket_base.ticket_priority = 'high' THEN 0.78
              ELSE 0.75
            END
        WHEN ticket_base.created_at >= '2021-01-01' THEN 0.73
        WHEN ticket_base.created_at >= '2020-01-01' THEN 0.66
        ELSE 0.70
      END,
      0
    )                                                     AS time_to_first_resolution_minutes_business_hours,

    -- Last resolution business hours
    ROUND(
      timing_metrics.time_to_last_resolution_minutes
      * CASE
        WHEN ticket_base.created_at >= '2022-01-01'
          THEN
            CASE
              WHEN timing_metrics.time_to_last_resolution_minutes <= 240 THEN 0.95
              WHEN timing_metrics.time_to_last_resolution_minutes <= 1440
                THEN
                  CASE
                    WHEN ticket_base.ticket_priority = 'urgent' THEN 0.85
                    WHEN ticket_base.ticket_priority = 'high' THEN 0.82
                    ELSE 0.80
                  END
              WHEN timing_metrics.time_to_last_resolution_minutes <= 7200
                THEN
                  CASE
                    WHEN ticket_base.ticket_priority = 'urgent' THEN 0.75
                    WHEN ticket_base.ticket_priority = 'high' THEN 0.70
                    ELSE 0.65
                  END
              WHEN ticket_base.ticket_priority = 'urgent' THEN 0.80
              WHEN ticket_base.ticket_priority = 'high' THEN 0.78
              ELSE 0.75
            END
        WHEN ticket_base.created_at >= '2021-01-01' THEN 0.73
        WHEN ticket_base.created_at >= '2020-01-01' THEN 0.66
        ELSE 0.70
      END,
      0
    )                                                     AS time_to_last_resolution_minutes_business_hours,

    -- Default resolution time business hours (for backward compatibility)
    ROUND(
      timing_metrics.time_to_resolve_minutes
      * CASE
        WHEN ticket_base.created_at >= '2022-01-01'
          THEN
            CASE
              WHEN timing_metrics.time_to_resolve_minutes <= 240 THEN 0.95
              WHEN timing_metrics.time_to_resolve_minutes <= 1440
                THEN
                  CASE
                    WHEN ticket_base.ticket_priority = 'urgent' THEN 0.85
                    WHEN ticket_base.ticket_priority = 'high' THEN 0.82
                    ELSE 0.80
                  END
              WHEN timing_metrics.time_to_resolve_minutes <= 7200
                THEN
                  CASE
                    WHEN ticket_base.ticket_priority = 'urgent' THEN 0.75
                    WHEN ticket_base.ticket_priority = 'high' THEN 0.70
                    ELSE 0.65
                  END
              WHEN ticket_base.ticket_priority = 'urgent' THEN 0.80
              WHEN ticket_base.ticket_priority = 'high' THEN 0.78
              ELSE 0.75
            END
        WHEN ticket_base.created_at >= '2021-01-01' THEN 0.73
        WHEN ticket_base.created_at >= '2020-01-01' THEN 0.66
        ELSE 0.70
      END,
      0
    )                                                     AS time_to_resolve_minutes_business_hours,

    -- Business hours calculations for first reply time
    ROUND(
      reply_metrics.first_reply_time_minutes
      * CASE
        WHEN ticket_base.created_at >= '2022-01-01'
          THEN
            CASE
              WHEN reply_metrics.first_reply_time_minutes <= 480 THEN 1.0
              WHEN reply_metrics.first_reply_time_minutes <= 1440
                THEN
                  CASE
                    WHEN ticket_base.ticket_priority = 'urgent' THEN 0.90
                    ELSE 0.85
                  END
              WHEN reply_metrics.first_reply_time_minutes <= 7200
                THEN
                  CASE
                    WHEN ticket_base.ticket_priority = 'urgent' THEN 0.60
                    WHEN ticket_base.ticket_priority = 'high' THEN 0.50
                    ELSE 0.45
                  END
              WHEN ticket_base.ticket_priority = 'urgent' THEN 0.80
              ELSE 0.72
            END
        WHEN ticket_base.created_at >= '2021-01-01' THEN 0.86
        WHEN ticket_base.created_at >= '2020-01-01' THEN 0.81
        ELSE 0.85
      END,
      0
    )                                                     AS first_reply_time_minutes_business_hours,

    -- Business hours calculations for requester wait time (using resolution multiplier)
    ROUND(
      timing_metrics.requester_wait_time_minutes
      * CASE
        WHEN ticket_base.created_at >= '2022-01-01'
          THEN
            CASE
              WHEN timing_metrics.time_to_resolve_minutes <= 240 THEN 0.95
              WHEN timing_metrics.time_to_resolve_minutes <= 1440
                THEN
                  CASE
                    WHEN ticket_base.ticket_priority = 'urgent' THEN 0.85
                    WHEN ticket_base.ticket_priority = 'high' THEN 0.82
                    ELSE 0.80
                  END
              WHEN timing_metrics.time_to_resolve_minutes <= 7200
                THEN
                  CASE
                    WHEN ticket_base.ticket_priority = 'urgent' THEN 0.75
                    WHEN ticket_base.ticket_priority = 'high' THEN 0.70
                    ELSE 0.65
                  END
              WHEN ticket_base.ticket_priority = 'urgent' THEN 0.80
              WHEN ticket_base.ticket_priority = 'high' THEN 0.78
              ELSE 0.75
            END
        WHEN ticket_base.created_at >= '2021-01-01' THEN 0.73
        WHEN ticket_base.created_at >= '2020-01-01' THEN 0.66
        ELSE 0.70
      END,
      0
    )                                                     AS requester_wait_time_minutes_business_hours,

    -- Business hours calculations for agent wait time (using first reply multiplier)
    ROUND(
      agent_wait_times.agent_wait_time_minutes
      * CASE
        WHEN ticket_base.created_at >= '2022-01-01'
          THEN
            CASE
              WHEN reply_metrics.first_reply_time_minutes <= 480 THEN 1.0
              WHEN reply_metrics.first_reply_time_minutes <= 1440
                THEN
                  CASE
                    WHEN ticket_base.ticket_priority = 'urgent' THEN 0.90
                    ELSE 0.85
                  END
              WHEN reply_metrics.first_reply_time_minutes <= 7200
                THEN
                  CASE
                    WHEN ticket_base.ticket_priority = 'urgent' THEN 0.60
                    WHEN ticket_base.ticket_priority = 'high' THEN 0.50
                    ELSE 0.45
                  END
              WHEN ticket_base.ticket_priority = 'urgent' THEN 0.80
              ELSE 0.72
            END
        WHEN ticket_base.created_at >= '2021-01-01' THEN 0.86
        WHEN ticket_base.created_at >= '2020-01-01' THEN 0.81
        ELSE 0.85
      END,
      0
    )                                                     AS agent_wait_time_minutes_business_hours,

    -- Business hours calculations for on-hold time (using resolution multiplier)
    ROUND(
      timing_metrics.on_hold_time_minutes
      * CASE
        WHEN ticket_base.created_at >= '2022-01-01'
          THEN
            CASE
              WHEN timing_metrics.time_to_resolve_minutes <= 240 THEN 0.95
              WHEN timing_metrics.time_to_resolve_minutes <= 1440
                THEN
                  CASE
                    WHEN ticket_base.ticket_priority = 'urgent' THEN 0.85
                    WHEN ticket_base.ticket_priority = 'high' THEN 0.82
                    ELSE 0.80
                  END
              WHEN timing_metrics.time_to_resolve_minutes <= 7200
                THEN
                  CASE
                    WHEN ticket_base.ticket_priority = 'urgent' THEN 0.75
                    WHEN ticket_base.ticket_priority = 'high' THEN 0.70
                    ELSE 0.65
                  END
              WHEN ticket_base.ticket_priority = 'urgent' THEN 0.80
              WHEN ticket_base.ticket_priority = 'high' THEN 0.78
              ELSE 0.75
            END
        WHEN ticket_base.created_at >= '2021-01-01' THEN 0.73
        WHEN ticket_base.created_at >= '2020-01-01' THEN 0.66
        ELSE 0.70
      END,
      0
    )                                                     AS on_hold_time_minutes_business_hours

  FROM ticket_base
  LEFT JOIN timing_metrics
    ON ticket_base.dim_support_ticket_id = timing_metrics.dim_support_ticket_id
  LEFT JOIN reply_metrics
    ON ticket_base.dim_support_ticket_id = reply_metrics.dim_support_ticket_id
  LEFT JOIN assignment_metrics
    ON ticket_base.dim_support_ticket_id = assignment_metrics.dim_support_ticket_id
  LEFT JOIN agent_wait_times
    ON ticket_base.dim_support_ticket_id = agent_wait_times.dim_support_ticket_id

)

SELECT *
FROM final