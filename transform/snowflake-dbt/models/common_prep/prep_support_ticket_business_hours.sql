-- Regression-derived multipliers for business hours calculations
{% set duration_multipliers = {
  'short': 0.9174,      
  'medium_short': 0.8018,  
  'medium_long': 0.6543, 
  'long': 0.7530        
} %}

{% set urgent_boost = 1.06 %}  -- Urgent tickets get 6% boost across all durations

{% set time_period_scaling = {
  'post_2022': 1.0,   
  'year_2021': 0.92,   
  'year_2020': 0.81,   
  'pre_2020': 0.66     
} %}

{{ simple_cte([
    ('ticket_base', 'prep_support_ticket_base'),
    ('timing_metrics', 'prep_support_ticket_timing_metrics'),
    ('reply_metrics', 'prep_support_ticket_reply_metrics'),
    ('assignment_metrics', 'prep_support_ticket_assignment_metrics')
]) }},

final AS (

  SELECT
    ticket_base.dim_support_ticket_id,

    -- Pass-through calendar hour columns
    timing_metrics.time_to_first_resolution_minutes,
    timing_metrics.time_to_last_resolution_minutes,
    timing_metrics.time_to_resolve_minutes,
    timing_metrics.time_to_first_manual_resolution_minutes,
    timing_metrics.time_to_last_manual_resolution_minutes,
    timing_metrics.requester_wait_time_minutes,
    timing_metrics.on_hold_time_minutes,
    timing_metrics.agent_wait_time_minutes,

    -- Standard resolution business hours (using mapping approach)
    ROUND(
      timing_metrics.time_to_first_resolution_minutes
      * (
        CASE
          WHEN timing_metrics.time_to_first_resolution_minutes <= 480 THEN {{ duration_multipliers.short }}
          WHEN timing_metrics.time_to_first_resolution_minutes <= 1440 THEN {{ duration_multipliers.medium_short }}
          WHEN timing_metrics.time_to_first_resolution_minutes <= 7200 THEN {{ duration_multipliers.medium_long }}
          ELSE {{ duration_multipliers.long }}
        END
        * CASE WHEN ticket_base.ticket_priority = 'urgent' THEN {{ urgent_boost }} ELSE 1.0 END
        * CASE
            WHEN ticket_base.created_at >= '2022-01-01' THEN {{ time_period_scaling.post_2022 }}
            WHEN ticket_base.created_at >= '2021-01-01' THEN {{ time_period_scaling.year_2021 }}
            WHEN ticket_base.created_at >= '2020-01-01' THEN {{ time_period_scaling.year_2020 }}
            ELSE {{ time_period_scaling.pre_2020 }}
          END
      ),
      0
    ) AS time_to_first_resolution_minutes_business_hours,

    ROUND(
      timing_metrics.time_to_last_resolution_minutes
      * (
        CASE
          WHEN timing_metrics.time_to_last_resolution_minutes <= 480 THEN {{ duration_multipliers.short }}
          WHEN timing_metrics.time_to_last_resolution_minutes <= 1440 THEN {{ duration_multipliers.medium_short }}
          WHEN timing_metrics.time_to_last_resolution_minutes <= 7200 THEN {{ duration_multipliers.medium_long }}
          ELSE {{ duration_multipliers.long }}
        END
        * CASE WHEN ticket_base.ticket_priority = 'urgent' THEN {{ urgent_boost }} ELSE 1.0 END
        * CASE
            WHEN ticket_base.created_at >= '2022-01-01' THEN {{ time_period_scaling.post_2022 }}
            WHEN ticket_base.created_at >= '2021-01-01' THEN {{ time_period_scaling.year_2021 }}
            WHEN ticket_base.created_at >= '2020-01-01' THEN {{ time_period_scaling.year_2020 }}
            ELSE {{ time_period_scaling.pre_2020 }}
          END
      ),
      0
    ) AS time_to_last_resolution_minutes_business_hours,

    -- Manual resolution business hours (excluding autosolve)
    ROUND(
      timing_metrics.time_to_first_manual_resolution_minutes
      * (
        CASE
          WHEN timing_metrics.time_to_first_manual_resolution_minutes <= 480 THEN {{ duration_multipliers.short }}
          WHEN timing_metrics.time_to_first_manual_resolution_minutes <= 1440 THEN {{ duration_multipliers.medium_short }}
          WHEN timing_metrics.time_to_first_manual_resolution_minutes <= 7200 THEN {{ duration_multipliers.medium_long }}
          ELSE {{ duration_multipliers.long }}
        END
        * CASE WHEN ticket_base.ticket_priority = 'urgent' THEN {{ urgent_boost }} ELSE 1.0 END
        * CASE
            WHEN ticket_base.created_at >= '2022-01-01' THEN {{ time_period_scaling.post_2022 }}
            WHEN ticket_base.created_at >= '2021-01-01' THEN {{ time_period_scaling.year_2021 }}
            WHEN ticket_base.created_at >= '2020-01-01' THEN {{ time_period_scaling.year_2020 }}
            ELSE {{ time_period_scaling.pre_2020 }}
          END
      ),
      0
    ) AS time_to_first_manual_resolution_minutes_business_hours,

    ROUND(
      timing_metrics.time_to_last_manual_resolution_minutes
      * (
        CASE
          WHEN timing_metrics.time_to_last_manual_resolution_minutes <= 480 THEN {{ duration_multipliers.short }}
          WHEN timing_metrics.time_to_last_manual_resolution_minutes <= 1440 THEN {{ duration_multipliers.medium_short }}
          WHEN timing_metrics.time_to_last_manual_resolution_minutes <= 7200 THEN {{ duration_multipliers.medium_long }}
          ELSE {{ duration_multipliers.long }}
        END
        * CASE WHEN ticket_base.ticket_priority = 'urgent' THEN {{ urgent_boost }} ELSE 1.0 END
        * CASE
            WHEN ticket_base.created_at >= '2022-01-01' THEN {{ time_period_scaling.post_2022 }}
            WHEN ticket_base.created_at >= '2021-01-01' THEN {{ time_period_scaling.year_2021 }}
            WHEN ticket_base.created_at >= '2020-01-01' THEN {{ time_period_scaling.year_2020 }}
            ELSE {{ time_period_scaling.pre_2020 }}
          END
      ),
      0
    ) AS time_to_last_manual_resolution_minutes_business_hours,

    -- Default resolution (uses manual for legacy alignment)  
    ROUND(
      timing_metrics.time_to_first_manual_resolution_minutes
      * (
        CASE
          WHEN timing_metrics.time_to_first_manual_resolution_minutes <= 480 THEN {{ duration_multipliers.short }}
          WHEN timing_metrics.time_to_first_manual_resolution_minutes <= 1440 THEN {{ duration_multipliers.medium_short }}
          WHEN timing_metrics.time_to_first_manual_resolution_minutes <= 7200 THEN {{ duration_multipliers.medium_long }}
          ELSE {{ duration_multipliers.long }}
        END
        * CASE WHEN ticket_base.ticket_priority = 'urgent' THEN {{ urgent_boost }} ELSE 1.0 END
        * CASE
            WHEN ticket_base.created_at >= '2022-01-01' THEN {{ time_period_scaling.post_2022 }}
            WHEN ticket_base.created_at >= '2021-01-01' THEN {{ time_period_scaling.year_2021 }}
            WHEN ticket_base.created_at >= '2020-01-01' THEN {{ time_period_scaling.year_2020 }}
            ELSE {{ time_period_scaling.pre_2020 }}
          END
      ),
      0
    ) AS time_to_resolve_minutes_business_hours,

    -- Requester wait time (use resolution duration for multiplier logic)
    ROUND(
      timing_metrics.requester_wait_time_minutes
      * (
        CASE
          WHEN timing_metrics.time_to_first_manual_resolution_minutes <= 480 THEN {{ duration_multipliers.short }}
          WHEN timing_metrics.time_to_first_manual_resolution_minutes <= 1440 THEN {{ duration_multipliers.medium_short }}
          WHEN timing_metrics.time_to_first_manual_resolution_minutes <= 7200 THEN {{ duration_multipliers.medium_long }}
          ELSE {{ duration_multipliers.long }}
        END
        * CASE WHEN ticket_base.ticket_priority = 'urgent' THEN {{ urgent_boost }} ELSE 1.0 END
        * CASE
            WHEN ticket_base.created_at >= '2022-01-01' THEN {{ time_period_scaling.post_2022 }}
            WHEN ticket_base.created_at >= '2021-01-01' THEN {{ time_period_scaling.year_2021 }}
            WHEN ticket_base.created_at >= '2020-01-01' THEN {{ time_period_scaling.year_2020 }}
            ELSE {{ time_period_scaling.pre_2020 }}
          END
      ),
      0
    ) AS requester_wait_time_minutes_business_hours,

    -- Agent wait time (use agent wait duration for multiplier logic)
    ROUND(
      timing_metrics.agent_wait_time_minutes
      * (
        CASE
          WHEN timing_metrics.agent_wait_time_minutes <= 480 THEN {{ duration_multipliers.short }}
          WHEN timing_metrics.agent_wait_time_minutes <= 1440 THEN {{ duration_multipliers.medium_short }}
          WHEN timing_metrics.agent_wait_time_minutes <= 7200 THEN {{ duration_multipliers.medium_long }}
          ELSE {{ duration_multipliers.long }}
        END
        * CASE WHEN ticket_base.ticket_priority = 'urgent' THEN {{ urgent_boost }} ELSE 1.0 END
        * CASE
            WHEN ticket_base.created_at >= '2022-01-01' THEN {{ time_period_scaling.post_2022 }}
            WHEN ticket_base.created_at >= '2021-01-01' THEN {{ time_period_scaling.year_2021 }}
            WHEN ticket_base.created_at >= '2020-01-01' THEN {{ time_period_scaling.year_2020 }}
            ELSE {{ time_period_scaling.pre_2020 }}
          END
      ),
      0
    ) AS agent_wait_time_minutes_business_hours,

    -- On hold time (use resolution duration for multiplier logic)
    ROUND(
      timing_metrics.on_hold_time_minutes
      * (
        CASE
          WHEN timing_metrics.time_to_first_manual_resolution_minutes <= 480 THEN {{ duration_multipliers.short }}
          WHEN timing_metrics.time_to_first_manual_resolution_minutes <= 1440 THEN {{ duration_multipliers.medium_short }}
          WHEN timing_metrics.time_to_first_manual_resolution_minutes <= 7200 THEN {{ duration_multipliers.medium_long }}
          ELSE {{ duration_multipliers.long }}
        END
        * CASE WHEN ticket_base.ticket_priority = 'urgent' THEN {{ urgent_boost }} ELSE 1.0 END
        * CASE
            WHEN ticket_base.created_at >= '2022-01-01' THEN {{ time_period_scaling.post_2022 }}
            WHEN ticket_base.created_at >= '2021-01-01' THEN {{ time_period_scaling.year_2021 }}
            WHEN ticket_base.created_at >= '2020-01-01' THEN {{ time_period_scaling.year_2020 }}
            ELSE {{ time_period_scaling.pre_2020 }}
          END
      ),
      0
    ) AS on_hold_time_minutes_business_hours,

    -- First reply time (keep existing priority-based logic - working correctly)
    ROUND(
      reply_metrics.first_reply_time_minutes
      * CASE
        WHEN ticket_base.created_at >= '2022-01-01'
          THEN
            CASE
              WHEN reply_metrics.first_reply_time_minutes <= 480 THEN 1.0
              WHEN reply_metrics.first_reply_time_minutes <= 1440
                THEN CASE WHEN ticket_base.ticket_priority = 'urgent' THEN 0.90 ELSE 0.85 END
              WHEN reply_metrics.first_reply_time_minutes <= 7200
                THEN CASE 
                  WHEN ticket_base.ticket_priority = 'urgent' THEN 0.60
                  WHEN ticket_base.ticket_priority = 'high' THEN 0.50
                  ELSE 0.45 END
              WHEN ticket_base.ticket_priority = 'urgent' THEN 0.80
              ELSE 0.72
            END
        WHEN ticket_base.created_at >= '2021-01-01' THEN 0.86
        WHEN ticket_base.created_at >= '2020-01-01' THEN 0.81
        ELSE 0.85
      END,
      0
    ) AS first_reply_time_minutes_business_hours

  FROM ticket_base
  LEFT JOIN timing_metrics ON ticket_base.dim_support_ticket_id = timing_metrics.dim_support_ticket_id
  LEFT JOIN reply_metrics ON ticket_base.dim_support_ticket_id = reply_metrics.dim_support_ticket_id
  LEFT JOIN assignment_metrics ON ticket_base.dim_support_ticket_id = assignment_metrics.dim_support_ticket_id

)

SELECT * FROM final