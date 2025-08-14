# Marketing Progressed Pipeline (MPP) Enhancement Documentation

## Overview
This document details the implementation of Marketing Progressed Pipeline (MPP) attribution model enhancements to the `mart_crm_attribution_touchpoint` model in the GitLab Data Team analytics repository.

## Business Context
The MPP attribution model provides enhanced attribution weighting for marketing touchpoints that occur during specific opportunity lifecycle stages, particularly focusing on touchpoints that happen after pipeline creation but before key forecast progression milestones.

## Implementation Summary

### New Fields Added

#### 1. `touchpoint_forecast_stage` (VARCHAR)
- **Description**: Captures the forecast category (Pipeline, Best Case, Commit, Closed, Omitted) that was active at the time of the touchpoint
- **Business Logic**: Uses the closest snapshot date from `fct_crm_opportunity_daily_snapshot` to determine the forecast stage at touchpoint date
- **Usage**: Enables analysis of touchpoint effectiveness by opportunity stage

#### 2. `first_forecast_progression_date` (DATE)  
- **Description**: The first date when an opportunity progressed from Pipeline to a higher forecast stage (Best Case, Commit, Closed) or from Omitted to Pipeline
- **Business Logic**: Uses window functions to identify the minimum date of forecast category progression per opportunity
- **Usage**: Defines the boundary for the 90-day MPP lookback period

#### 3. `mpp_model_weight` (NUMBER)
- **Description**: Normalized attribution weight for the MPP model, ensuring weights sum to 1.0 per opportunity
- **Business Logic**: 
  - Base formula: `0.12 + seed_weight_value` from the `marketing_progressed_pipeline_touchpoint_model_weights` seed file
  - Applied to touchpoints within 90-day window (after `pipeline_created_date` and before `first_forecast_progression_date + 90 days`)
  - Normalized so sum of all MPP weights per opportunity equals 1.0
- **Usage**: Provides proportional attribution credit for marketing influence during opportunity progression

### Technical Implementation Details

#### CTEs Added
1. **`mpp_forecast_progression`**: Calculates first forecast progression date per opportunity
2. **`mpp_touchpoint_forecast_stage`**: Determines forecast stage at touchpoint date using closest snapshot
3. **`mpp_base_weights`**: Joins touchpoints with seed weights and applies 90-day filtering
4. **`mpp_normalized_weights`**: Normalizes weights to sum to 1.0 per opportunity

#### Seed File Integration
- **File**: `marketing_progressed_pipeline_touchpoint_model_weights.csv`
- **Structure**: Maps `touchpoint_offer_type` to `model_weight` values
- **Join Logic**: LEFT JOIN on `dim_crm_touchpoint.touchpoint_offer_type`

#### 90-Day Lookback Logic
```sql
WHERE 
  dim_crm_touchpoint.bizible_touchpoint_date >= fct_crm_opportunity.pipeline_created_date
  AND (mpp_forecast_progression.first_forecast_progression_date IS NULL 
       OR dim_crm_touchpoint.bizible_touchpoint_date <= mpp_forecast_progression.first_forecast_progression_date + INTERVAL '90 days')
```

### Data Quality & Testing

#### Schema Tests Added
1. **MPP Weight Sum Test**: Validates that `mpp_model_weight` sums to 1.0 per opportunity (within 0.01 tolerance)
2. **Field Documentation**: Added comprehensive descriptions for all new fields in schema.yml

#### Test SQL
```sql
select
  dim_crm_opportunity_id,
  abs(sum(mpp_model_weight) - 1.0) as weight_deviation
from {{ ref('mart_crm_attribution_touchpoint') }}
where mpp_model_weight > 0
group by dim_crm_opportunity_id
having weight_deviation > 0.01
```

### Performance Considerations
- **Materialization**: Table materialization maintained for performance
- **Indexing**: Existing indexes on `dim_crm_opportunity_id` and `dim_crm_touchpoint_id` support new JOINs
- **Impact**: Additional CTEs add computational complexity but provide necessary business logic

### Downstream Impact Analysis
- **Compatibility**: New fields are additive - existing downstream models unaffected
- **Referenced Models**: 
  - Data Science ML models (propensity models, forecasting)
  - Marketing reporting tables (rpt_l2r_campaign_interactions, rpt_lead_to_revenue, etc.)
  - Event performance and demand generation reports
- **Breaking Changes**: None - all existing field names and structures preserved

### Files Modified
1. **`transform/snowflake-dbt/models/common_mart_marketing/mart_crm_attribution_touchpoint.sql`**
   - Added MPP calculation logic
   - Added new field selections
   - Added required JOINs

2. **`transform/snowflake-dbt/models/common_mart_marketing/schema.yml`**
   - Added data quality tests
   - Added field documentation

3. **`transform/snowflake-dbt/data/marketing_progressed_pipeline_touchpoint_model_weights.csv`**
   - Seed file with touchpoint type to weight mappings

### Maintenance & Monitoring
- **Seed File Updates**: Marketing team can update weight values by modifying the CSV seed file
- **Data Quality**: Monitor MPP weight sum test to ensure normalization accuracy
- **Performance**: Monitor model build times for any degradation

### Future Enhancements
- **Additional Attribution Models**: Framework supports adding other custom attribution models
- **Dynamic Weight Updates**: Potential for ML-driven weight optimization
- **Extended Lookback Periods**: Business may request different time windows for different touchpoint types

## Contact Information
- **Implementation**: GitLab Data Team
- **Business Owner**: Marketing Analytics Team  
- **Technical Questions**: Data Engineering Team