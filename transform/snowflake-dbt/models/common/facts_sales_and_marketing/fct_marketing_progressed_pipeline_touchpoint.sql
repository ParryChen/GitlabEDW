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
      )                                                   AS previous_touchpoint_forecast_stage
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
    forecast_snapshots_for_opportunities.previous_touchpoint_forecast_stage,
    COALESCE(GET(stage_ranks.rank_map, forecast_snapshots_for_opportunities.previous_touchpoint_forecast_stage), -1)::INT AS prev_rank,
    GET(stage_ranks.rank_map, forecast_snapshots_for_opportunities.current_forecast_stage)::INT                           AS curr_rank,

    -- The business logic for determining forward progressions is as follows:
    -- 1. Where an opportunity did not have a previous forecast and then receives Best Case or Commit
    -- 2. When an opportunity's lastest forecast rank was higher than the previous non-null forecast
    -- this uses the mapping from strings to numberic ranks in the stage_ranks CTE above
    COALESCE(
      (forecast_snapshots_for_opportunities.previous_touchpoint_forecast_stage IS NULL AND curr_rank >= 2) -- Initial Best Case or Commit
      OR (prev_rank >= 0 AND curr_rank > prev_rank), FALSE
    )                                                                                                                     AS forward_progression_flag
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

-- Touchpoint data with MPP calculations
touchpoint_mpp_base AS (
  SELECT
    prep_crm_attribution_touchpoint.touchpoint_id                                                                            AS dim_crm_touchpoint_id,
    prep_crm_attribution_touchpoint.opportunity_id                                                                           AS dim_crm_opportunity_id,
    prep_crm_attribution_touchpoint.dim_crm_person_id,
    prep_crm_attribution_touchpoint.bizible_touchpoint_date,
    prep_crm_attribution_touchpoint.touchpoint_offer_type,
    prep_crm_attribution_touchpoint.bizible_marketing_channel,

    -- Opportunity progression data (still needed for MPP calculations in final CTE)
    opportunity_first_forward_progressions.first_forecast_progression_date,
    opportunity_first_forward_progressions.pipeline_created_date,
    opportunity_first_forward_progressions.close_date,

    -- Get the most recent forecast stage as of the touchpoint date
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
  INNER JOIN opportunity_first_forward_progressions
    ON prep_crm_attribution_touchpoint.opportunity_id = opportunity_first_forward_progressions.dim_crm_opportunity_id
  -- Join to get forecast stage as of touchpoint date
  LEFT JOIN forecast_snapshots_for_opportunities AS forecast_snapshots
    ON prep_crm_attribution_touchpoint.opportunity_id = forecast_snapshots.dim_crm_opportunity_id
    AND forecast_snapshots.snapshot_date <= prep_crm_attribution_touchpoint.bizible_touchpoint_date
  WHERE prep_crm_attribution_touchpoint.is_deleted = FALSE
  
  -- Ensure we get only one row per touchpoint with the most recent forecast
  QUALIFY ROW_NUMBER() OVER (
    PARTITION BY prep_crm_attribution_touchpoint.touchpoint_id
    ORDER BY COALESCE(forecast_snapshots.snapshot_date, '1900-01-01'::DATE) DESC
  ) = 1
),

-- Add previous and next forecast stages
touchpoint_with_forecast_stages AS (
  SELECT
    touchpoint_mpp_base.*,
    
    -- Get previous and next forecast stages from the opportunity's progression
    LAG(all_forecasts.current_forecast_stage) 
      OVER (
        PARTITION BY touchpoint_mpp_base.dim_crm_opportunity_id 
        ORDER BY all_forecasts.snapshot_date
      ) AS previous_touchpoint_forecast_stage,
      
    LEAD(all_forecasts.current_forecast_stage) 
      OVER (
        PARTITION BY touchpoint_mpp_base.dim_crm_opportunity_id 
        ORDER BY all_forecasts.snapshot_date
      ) AS next_touchpoint_forecast_stage

  FROM touchpoint_mpp_base
  -- Join to ALL forecast snapshots to properly calculate prev/next
  LEFT JOIN forecast_snapshots_for_opportunities AS all_forecasts
    ON touchpoint_mpp_base.dim_crm_opportunity_id = all_forecasts.dim_crm_opportunity_id
    
  -- Deduplicate to one row per touchpoint  
  QUALIFY ROW_NUMBER() OVER (
    PARTITION BY touchpoint_mpp_base.dim_crm_touchpoint_id
    ORDER BY all_forecasts.snapshot_date DESC
  ) = 1
),

-- Final CTE with MPP logic and model weights
mpp_final AS (
  SELECT
    touchpoint_with_forecast_stages.dim_crm_touchpoint_id,
    touchpoint_with_forecast_stages.dim_crm_opportunity_id,
    touchpoint_with_forecast_stages.dim_crm_person_id,
    touchpoint_with_forecast_stages.bizible_touchpoint_date,
    touchpoint_with_forecast_stages.touchpoint_offer_type,
    touchpoint_with_forecast_stages.bizible_marketing_channel,
    touchpoint_with_forecast_stages.first_forecast_progression_date,
    
    -- Days from touchpoint to first progression
    DATEDIFF(
      DAY, touchpoint_with_forecast_stages.bizible_touchpoint_date,
      touchpoint_with_forecast_stages.first_forecast_progression_date
    ) AS touchpoint_to_first_progression_days,

    -- MPP touchpoint flag
    COALESCE(
      touchpoint_to_first_progression_days <= 90
      AND touchpoint_with_forecast_stages.bizible_touchpoint_date > touchpoint_with_forecast_stages.pipeline_created_date
      AND touchpoint_with_forecast_stages.bizible_touchpoint_date <= touchpoint_with_forecast_stages.close_date, 
      FALSE
    ) AS is_mpp_touchpoint_flag,
    
    COALESCE(touchpoint_with_forecast_stages.previous_touchpoint_forecast_stage, 'Unknown') AS previous_touchpoint_forecast_stage,
    touchpoint_with_forecast_stages.touchpoint_forecast_stage,
    COALESCE(touchpoint_with_forecast_stages.next_touchpoint_forecast_stage, 'Unknown') AS next_touchpoint_forecast_stage,

    COALESCE(mpp_model_weights.model_weight, 0) + 0.12 AS base_mpp_weight, -- Base MPP weight (0.12 + model weight)

    -- Sum of all MPP weights for this opportunity (only for MPP touchpoints)
    SUM(CASE WHEN is_mpp_touchpoint_flag THEN base_mpp_weight ELSE 0 END)
      OVER (PARTITION BY touchpoint_with_forecast_stages.dim_crm_opportunity_id) AS total_opp_mpp_weight,

    -- MPP opportunity flag - opportunity level flag if any touchpoint qualifies
    MAX(is_mpp_touchpoint_flag)
      OVER (PARTITION BY touchpoint_with_forecast_stages.dim_crm_opportunity_id) AS is_mpp_opportunity_flag,

    -- Normalized MPP model weight (adds up to 1)
    CASE
      WHEN is_mpp_touchpoint_flag AND total_opp_mpp_weight > 0
        THEN base_mpp_weight / NULLIF(total_opp_mpp_weight, 0)
      ELSE 0
    END AS mpp_model_weight
    
  FROM touchpoint_with_forecast_stages
  -- MOVED HERE: mpp_model_weights join  
  LEFT JOIN mpp_model_weights
    ON touchpoint_with_forecast_stages.touchpoint_offer_type = mpp_model_weights.touchpoint_offer_type
)

SELECT *
FROM mpp_final
