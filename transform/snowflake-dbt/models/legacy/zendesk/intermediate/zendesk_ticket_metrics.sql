{{config({
    "schema": "legacy"
})}}

WITH source AS (
    SELECT
        -- Basic identifiers (matching legacy format)
        dim_support_ticket_id                                         AS ticket_id,
        dim_support_ticket_id                                         AS ticket_metrics_id,

        -- Timestamps (matching legacy format)
        created_at,
        updated_at,
        solved_at,
        initially_assigned_at,
        assigned_at,
        assignee_updated_at,
        latest_comment_added_at,

        -- Agent wait time (business vs calendar hours fields)
        agent_wait_time_minutes_business_hours::FLOAT                 AS agent_wait_time_in_minutes_business_hours,
        agent_wait_time_minutes::FLOAT                                AS agent_wait_time_in_minutes_calendar_hours,

        -- Resolution time metrics (simplified naming)
        time_to_resolve_minutes_business_hours::FLOAT                 AS resolution_time_in_minutes_during_business_hours,
        time_to_resolve_minutes::FLOAT                                AS resolution_time_in_minutes_during_calendar_hours,

        -- On hold time (business vs calendar hours fields)
        on_hold_time_minutes_business_hours::FLOAT                    AS on_hold_time_in_minutes_during_business_hours,
        on_hold_time_minutes::FLOAT                                   AS on_hold_time_in_minutes_during_calendar_hours,

        -- Reply time (business vs calendar hours fields)
        first_reply_time_minutes_business_hours::FLOAT                AS reply_time_in_minutes_during_business_hours,
        first_reply_time_minutes::FLOAT                               AS reply_time_in_minutes_during_calendar_hours,

        -- Requester wait time (business vs calendar hours fields)
        requester_wait_time_minutes_business_hours::FLOAT             AS requester_wait_time_in_minutes_during_business_hours,
        requester_wait_time_minutes::FLOAT                            AS requester_wait_time_in_minutes_during_calendar_hours,

        -- Count metrics
        total_replies,
        reopens,
        assignee_station_number,
        group_station_number

    FROM {{ ref('fct_support_ticket') }}
),

renamed AS (
    SELECT
        *,
        /* The following is a stopgap solution to set the minimum value between resolution
           and reply time for calendar and business hours respectively.
           In Snowflake, LEAST will always return NULL if any input to the function is NULL.
           In the event all metrics are NULL, NULL should be returned */
        CASE
            WHEN resolution_time_in_minutes_during_calendar_hours IS NULL
              AND reply_time_in_minutes_during_calendar_hours IS NULL
            THEN NULL
            ELSE LEAST(
              COALESCE(resolution_time_in_minutes_during_calendar_hours, 50000000),
              -- 50,000,000 is roughly 100 years, sufficient to not be the LEAST value
              COALESCE(reply_time_in_minutes_during_calendar_hours, 50000000)
            )
        END                                                     AS sla_reply_time_calendar_hours,
        CASE
            WHEN resolution_time_in_minutes_during_business_hours IS NULL
              AND reply_time_in_minutes_during_business_hours IS NULL
            THEN NULL
            ELSE LEAST(
              COALESCE(resolution_time_in_minutes_during_business_hours, 50000000),
              COALESCE(reply_time_in_minutes_during_business_hours, 50000000)
            )
        END                                                     AS sla_reply_time_business_hours

    FROM source
)

SELECT *
FROM renamed