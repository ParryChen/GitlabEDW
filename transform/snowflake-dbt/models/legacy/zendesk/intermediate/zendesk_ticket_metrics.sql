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
      -- IDs (converted to match legacy NUMBER type)
      dim_support_ticket_id::NUMBER AS ticket_metrics_id, 
      dim_support_ticket_id::NUMBER AS ticket_id,

      -- Agent wait times - CONVERTED TO FLOAT
      ROUND(agent_wait_time_minutes_business_hours, 0)::FLOAT AS agent_wait_time_in_minutes_business_hours,
      ROUND(agent_wait_time_minutes, 0)::FLOAT AS agent_wait_time_in_minutes_calendar_hours,
      
      -- Resolution times - CONVERTED TO FLOAT
      ROUND(time_to_first_resolution_minutes_business_hours, 0)::FLOAT AS first_resolution_time_in_minutes_during_business_hours,
      ROUND(time_to_first_resolution_minutes, 0)::FLOAT AS first_resolution_time_in_minutes_during_calendar_hours,
      ROUND(time_to_last_resolution_minutes_business_hours, 0)::FLOAT AS full_resolution_time_in_minutes_during_business_hours,
      ROUND(time_to_last_resolution_minutes, 0)::FLOAT AS full_resolution_time_in_minutes_during_calendar_hours,
      
      -- Other timing metrics - ALL CONVERTED TO FLOAT
      ROUND(on_hold_time_minutes_business_hours, 0)::FLOAT AS on_hold_time_in_minutes_during_business_hours,
      ROUND(on_hold_time_minutes, 0)::FLOAT AS on_hold_time_in_minutes_during_calendar_hours,
      reopens::NUMBER,
      total_replies::NUMBER,
      
      -- Reply times - CONVERTED TO FLOAT  
      ROUND(first_reply_time_minutes_business_hours, 0)::FLOAT AS reply_time_in_minutes_during_business_hours,
      ROUND(first_reply_time_minutes, 0)::FLOAT AS reply_time_in_minutes_during_calendar_hours,
      
      -- Wait times - CONVERTED TO FLOAT
      ROUND(requester_wait_time_minutes_business_hours, 0)::FLOAT AS requester_wait_time_in_minutes_during_business_hours,
      ROUND(requester_wait_time_minutes, 0)::FLOAT AS requester_wait_time_in_minutes_during_calendar_hours,
      
      -- Station numbers - CONVERTED TO NUMBER
      assignee_station_number::NUMBER,
      group_station_number::NUMBER,

      -- Timestamps - CONVERTED TO TIMESTAMP_NTZ TO MATCH LEGACY
      created_at::TIMESTAMP_NTZ,
      assigned_at::TIMESTAMP_NTZ,
      initially_assigned_at::TIMESTAMP_NTZ,
      latest_comment_added_at::TIMESTAMP_NTZ,
      solved_at::TIMESTAMP_NTZ,
      updated_at::TIMESTAMP_NTZ,
      assignee_updated_at::TIMESTAMP_NTZ,
        
        -- SLA reply times adjusted 
        LEAST_IGNORE_NULLS(
            first_resolution_time_in_minutes_during_calendar_hours,
            full_resolution_time_in_minutes_during_calendar_hours,
            reply_time_in_minutes_during_calendar_hours
        )::FLOAT AS sla_reply_time_calendar_hours,

        LEAST_IGNORE_NULLS(
            first_resolution_time_in_minutes_during_business_hours,
            full_resolution_time_in_minutes_during_business_hours,
            reply_time_in_minutes_during_business_hours
        )::FLOAT AS sla_reply_time_business_hours

    FROM source

)

SELECT *
FROM final

