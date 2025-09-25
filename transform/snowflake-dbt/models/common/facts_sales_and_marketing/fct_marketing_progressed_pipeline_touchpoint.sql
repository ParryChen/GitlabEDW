{{ config(
    tags=["mnpi_exception"]
) }}

{{ simple_cte([
    ('prep_crm_opportunity','prep_crm_opportunity'),
    ('prep_crm_attribution_touchpoint','prep_crm_attribution_touchpoint'),
    ('mpp_model_weights','marketing_progressed_pipeline_touchpoint_model_weights')
]) }},

-- Create stage rank mapping with higher numbers for further progressions
stage_ranks AS (
  SELECT
    OBJECT_CONSTRUCT(
      'Omitted', 0,
      'Pipeline', 1,
      'Best Case', 2,
      'Commit', 3,
      'Closed', 4
    ) AS rank_map
),

forecast_snapshots_for_opportunities AS (
  SELECT
    opportunity_forecast_snapshots.dim_crm_opportunity_id,
    opportunity_forecast_snapshots.forecast_category_name AS current_forecast_stage,
    opportunity_forecast_snapshots.snapshot_date,
    opportunity_live_dates.arr_created_date               AS pipeline_created_date,
    opportunity_live_dates.close_date,
    opportunity_live_dates.is_net_arr_pipeline_created,
    LAG(opportunity_forecast_snapshots.forecast_category_name)
      OVER (
        PARTITION BY opportunity_forecast_snapshots.dim_crm_opportunity_id
        ORDER BY opportunity_forecast_snapshots.snapshot_date
      )                                                   AS previous_forecast_stage
  FROM prep_crm_opportunity AS opportunity_forecast_snapshots
  INNER JOIN prep_crm_opportunity AS opportunity_live_dates
    ON opportunity_forecast_snapshots.dim_crm_opportunity_id = opportunity_live_dates.dim_crm_opportunity_id
  WHERE opportunity_live_dates.is_net_arr_pipeline_created = TRUE -- only pipeline opportunities
    AND opportunity_live_dates.is_live = TRUE
),

forecasts_with_computed_fields AS (
  SELECT
    forecast_snapshots_for_opportunities.dim_crm_opportunity_id,
    forecast_snapshots_for_opportunities.current_forecast_stage,
    forecast_snapshots_for_opportunities.snapshot_date,
    forecast_snapshots_for_opportunities.pipeline_created_date,
    forecast_snapshots_for_opportunities.close_date,
    forecast_snapshots_for_opportunities.is_net_arr_pipeline_created,
    forecast_snapshots_for_opportunities.previous_forecast_stage,
    COALESCE(GET(stage_ranks.rank_map, forecast_snapshots_for_opportunities.previous_forecast_stage), -1)::INT AS prev_rank,
    GET(stage_ranks.rank_map, forecast_snapshots_for_opportunities.current_forecast_stage)::INT                AS curr_rank,

    -- The business logic for determining forward progressions is as follows:
    -- 1. Where an opportunity did not have a previous forecast and then receives Best Case or Commit
    -- 2. When an opportunity's lastest forecast rank was higher than the previous non-null forecast
    -- this uses the mapping from strings to numberic ranks in the stage_ranks CTE above
    COALESCE(
      (forecast_snapshots_for_opportunities.previous_forecast_stage IS NULL AND curr_rank >= 2) -- Initial Best Case or Commit
      OR (prev_rank >= 0 AND curr_rank > prev_rank), FALSE
    )                                                                                                          AS forward_progression_flag
  FROM forecast_snapshots_for_opportunities
  CROSS JOIN stage_ranks
),

-- Filter to only forward progressions and calculate first progression date
opportunity_first_forward_progressions AS (
  SELECT
    dim_crm_opportunity_id,
    pipeline_created_date,
    close_date,
    MIN(snapshot_date) AS first_forecast_progression_date
  FROM forecasts_with_computed_fields
  WHERE forward_progression_flag = TRUE
  GROUP BY 1, 2, 3
),

-- Touchpoint data with forecast stages 
touchpoint_mpp_base AS (
  SELECT
    prep_crm_attribution_touchpoint.touchpoint_id AS dim_crm_touchpoint_id,
    prep_crm_attribution_touchpoint.opportunity_id AS dim_crm_opportunity_id,
    prep_crm_attribution_touchpoint.dim_crm_person_id,
    prep_crm_attribution_touchpoint.bizible_touchpoint_date,
    prep_crm_attribution_touchpoint.touchpoint_offer_type,
    prep_crm_attribution_touchpoint.bizible_marketing_channel,

    -- Simple forecast stage lookup (as we did originally)
    COALESCE(
      LAST_VALUE(forecast_snapshots.current_forecast_stage) 
        OVER (
          PARTITION BY prep_crm_attribution_touchpoint.touchpoint_id
          ORDER BY forecast_snapshots.snapshot_date
          ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
        ), 
      'Pipeline'
    ) AS touchpoint_forecast_stage

  FROM prep_crm_attribution_touchpoint
  LEFT JOIN forecast_snapshots_for_opportunities AS forecast_snapshots
    ON prep_crm_attribution_touchpoint.opportunity_id = forecast_snapshots.dim_crm_opportunity_id
    AND forecast_snapshots.snapshot_date <= prep_crm_attribution_touchpoint.bizible_touchpoint_date
  WHERE prep_crm_attribution_touchpoint.is_deleted = FALSE
  
  QUALIFY ROW_NUMBER() OVER (
    PARTITION BY prep_crm_attribution_touchpoint.touchpoint_id
    ORDER BY COALESCE(forecast_snapshots.snapshot_date, '1900-01-01'::DATE) DESC
  ) = 1
),

-- NEW CTE: Find forecast progressions using existing forward progression logic
touchpoint_progression_analysis AS (
  SELECT 
    touchpoint_mpp_base.dim_crm_touchpoint_id,
    
    -- Get the next forward progression after this touchpoint using our existing logic
    MIN(progression_events.current_forecast_stage) AS touchpoint_forecast_stage_moved_to,
    
    -- How many days after the touchpoint did the progression occur?
    MIN(DATEDIFF(DAY, touchpoint_mpp_base.bizible_touchpoint_date, progression_events.snapshot_date)) AS days_to_progression
    
  FROM touchpoint_mpp_base
  INNER JOIN forecasts_with_computed_fields AS progression_events
    ON touchpoint_mpp_base.dim_crm_opportunity_id = progression_events.dim_crm_opportunity_id
    -- Look for forward progressions that happened after the touchpoint
    AND progression_events.snapshot_date > touchpoint_mpp_base.bizible_touchpoint_date
    -- Only include actual forward progressions (using our existing logic!)
    AND progression_events.forward_progression_flag = TRUE
    -- Only include progressions from the touchpoint's current stage
    AND progression_events.previous_forecast_stage = touchpoint_mpp_base.touchpoint_forecast_stage
  GROUP BY touchpoint_mpp_base.dim_crm_touchpoint_id
),

-- Add progression attribution to touchpoints
touchpoint_with_progression_attribution AS (
  SELECT 
    touchpoint_mpp_base.*,
    touchpoint_progression_analysis.touchpoint_forecast_stage_moved_to,
    touchpoint_progression_analysis.days_to_progression
    
  FROM touchpoint_mpp_base
  LEFT JOIN touchpoint_progression_analysis
    ON touchpoint_mpp_base.dim_crm_touchpoint_id = touchpoint_progression_analysis.dim_crm_touchpoint_id
),

-- Final CTE with MPP logic, model weights, and opportunity progression data
mpp_final AS (
  SELECT
    touchpoint_with_progression_attribution.dim_crm_touchpoint_id,
    touchpoint_with_progression_attribution.dim_crm_opportunity_id,
    touchpoint_with_progression_attribution.dim_crm_person_id,
    touchpoint_with_progression_attribution.bizible_touchpoint_date,
    touchpoint_with_progression_attribution.touchpoint_offer_type,
    touchpoint_with_progression_attribution.bizible_marketing_channel,
    
    -- Opportunity progression data
    opportunity_first_forward_progressions.first_forecast_progression_date,
    DATEDIFF(
      DAY, touchpoint_with_progression_attribution.bizible_touchpoint_date,
      opportunity_first_forward_progressions.first_forecast_progression_date
    ) AS touchpoint_to_first_progression_days,

    -- MPP touchpoint flag
    CASE 
        WHEN touchpoint_to_first_progression_days <= 90  -- Within 90 days before first forecast progression
        AND touchpoint_with_progression_attribution.bizible_touchpoint_date > opportunity_first_forward_progressions.pipeline_created_date 
        AND touchpoint_with_progression_attribution.bizible_touchpoint_date <= opportunity_first_forward_progressions.close_date
      THEN TRUE
      ELSE FALSE
    END AS is_mpp_touchpoint_flag,
    
    -- MPP opportunity flag - opportunity level flag if any touchpoint qualifies
    MAX(is_mpp_touchpoint_flag)
      OVER (PARTITION BY touchpoint_with_progression_attribution.dim_crm_opportunity_id) AS is_mpp_opportunity_flag,
    
    -- Core forecast stage field
    touchpoint_with_progression_attribution.touchpoint_forecast_stage,
    
    -- NEW ATTRIBUTION FIELDS for David's use case:
    touchpoint_with_progression_attribution.touchpoint_forecast_stage_moved_to,
    touchpoint_with_progression_attribution.days_to_progression,
    
    -- Helper fields for reporting
    CASE 
      WHEN touchpoint_forecast_stage_moved_to IS NOT NULL THEN TRUE 
      ELSE FALSE 
    END AS has_forecast_progression_attribution,
    
    CASE 
      WHEN touchpoint_forecast_stage_moved_to IS NOT NULL THEN
        touchpoint_forecast_stage || ' to ' || touchpoint_forecast_stage_moved_to
      ELSE NULL
    END AS forecast_progression_type,

    -- Marketing Progressed Pipeline Model weights
    -- Base MPP weight (0.12 + model weight)
    COALESCE(mpp_model_weights.model_weight, 0) + 0.12 AS base_mpp_weight,

    -- Sum of all MPP weights for this opportunity (only for MPP touchpoints)
    SUM(CASE WHEN is_mpp_touchpoint_flag THEN base_mpp_weight ELSE 0 END)
      OVER (PARTITION BY touchpoint_with_progression_attribution.dim_crm_opportunity_id) AS total_opp_mpp_weight,

    -- Normalized MPP model weight (adds up to 1)
    CASE
      WHEN is_mpp_touchpoint_flag AND total_opp_mpp_weight > 0
        THEN base_mpp_weight / NULLIF(total_opp_mpp_weight, 0)
      ELSE 0
    END AS mpp_model_weight
    
  FROM touchpoint_with_progression_attribution
  INNER JOIN opportunity_first_forward_progressions
    ON touchpoint_with_progression_attribution.dim_crm_opportunity_id = opportunity_first_forward_progressions.dim_crm_opportunity_id
  LEFT JOIN mpp_model_weights
    ON touchpoint_with_progression_attribution.touchpoint_offer_type = mpp_model_weights.touchpoint_offer_type
)

SELECT *
FROM mpp_final
