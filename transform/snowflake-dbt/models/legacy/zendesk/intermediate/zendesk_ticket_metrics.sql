{{config({
    "schema": "legacy"
  })
}}

WITH source AS (

    SELECT *
    FROM {{ ref('fct_support_ticket') }}

),

final AS (

    SELECT
        -- IDs
        dim_support_ticket_id AS ticket_metrics_id, 
        dim_support_ticket_id AS ticket_id,

        -- Agent wait times - FIXED COLUMN NAMES TO MATCH LEGACY
        ROUND(agent_wait_time_minutes_business_hours, 0)::FLOAT AS agent_wait_time_in_minutes_business_hours,
        ROUND(agent_wait_time_minutes, 0)::FLOAT AS agent_wait_time_in_minutes_calendar_hours,
        
        -- UPDATED: Resolution times - now expose both first and last resolution
        ROUND(time_to_first_manual_resolution_minutes_business_hours, 0)::FLOAT AS first_resolution_time_in_minutes_during_business_hours,
        ROUND(time_to_first_manual_resolution_minutes, 0)::FLOAT AS first_resolution_time_in_minutes_during_calendar_hours,
        ROUND(time_to_last_manual_resolution_minutes_business_hours, 0)::FLOAT AS full_resolution_time_in_minutes_during_business_hours,
        ROUND(time_to_last_manual_resolution_minutes, 0)::FLOAT AS full_resolution_time_in_minutes_during_calendar_hours,
        
        -- Default resolution time (configurable - currently using first resolution)
        ROUND(time_to_first_manual_resolution_minutes_business_hours, 0)::FLOAT AS resolution_time_in_minutes_during_business_hours,
        ROUND(time_to_first_manual_resolution_minutes, 0)::FLOAT AS resolution_time_in_minutes_during_calendar_hours,
        
        -- Other timing metrics
        ROUND(on_hold_time_minutes_business_hours, 0)::FLOAT AS on_hold_time_in_minutes_during_business_hours,
        ROUND(on_hold_time_minutes, 0)::FLOAT AS on_hold_time_in_minutes_during_calendar_hours,
        reopens,
        total_replies,
        
        -- Reply times  
        ROUND(first_reply_time_minutes_business_hours, 0)::FLOAT AS reply_time_in_minutes_during_business_hours,
        ROUND(first_reply_time_minutes, 0)::FLOAT AS reply_time_in_minutes_during_calendar_hours,
        
        -- Wait times - FIXED COLUMN NAMES TO MATCH LEGACY
        ROUND(requester_wait_time_minutes_business_hours, 0)::FLOAT AS requester_wait_time_in_minutes_during_business_hours,
        ROUND(requester_wait_time_minutes, 0)::FLOAT AS requester_wait_time_in_minutes_during_calendar_hours,
        
        -- Station numbers
        assignee_station_number,
        group_station_number,

        -- Timestamps
        created_at,
        assigned_at,
        initially_assigned_at,
        latest_comment_added_at,
        solved_at,  -- Default: first_solved_at
        updated_at,
        assignee_updated_at,
        
        -- SLA reply time calculations (using both first and full resolution) 
        CASE
            WHEN first_resolution_time_in_minutes_during_calendar_hours IS NULL
              AND full_resolution_time_in_minutes_during_calendar_hours IS NULL
              AND reply_time_in_minutes_during_calendar_hours IS NULL
            THEN NULL
            ELSE LEAST(
              COALESCE(first_resolution_time_in_minutes_during_calendar_hours, 50000000),
              COALESCE(full_resolution_time_in_minutes_during_calendar_hours, 50000000),
              COALESCE(reply_time_in_minutes_during_calendar_hours, 50000000)
            )
        END                                                 AS sla_reply_time_calendar_hours,
        
        CASE
            WHEN first_resolution_time_in_minutes_during_business_hours IS NULL
              AND full_resolution_time_in_minutes_during_business_hours IS NULL
              AND reply_time_in_minutes_during_business_hours IS NULL
            THEN NULL
            ELSE LEAST(
              COALESCE(first_resolution_time_in_minutes_during_business_hours, 50000000),
              COALESCE(full_resolution_time_in_minutes_during_business_hours, 50000000),
              COALESCE(reply_time_in_minutes_during_business_hours, 50000000)
            )
        END                                                 AS sla_reply_time_business_hours

    FROM source

)

SELECT *
FROM final

