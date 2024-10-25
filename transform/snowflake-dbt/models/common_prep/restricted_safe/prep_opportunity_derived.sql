{{
  config(
    tags=['six_hourly']
  )
}}

WITH source AS (
  SELECT *
  FROM {{ ref('prep_opportunity_day_grain') }}
),

net_iacv_to_net_arr_ratio AS (

  SELECT
    user_segment_stamped::VARCHAR                         AS user_segment_stamped,
    order_type::VARCHAR                                   AS order_type,
    COALESCE(ratio_net_iacv_to_net_arr::NUMBER(38,10), 0) AS ratio_net_iacv_to_net_arr
  FROM {{ ref('net_iacv_to_net_arr_ratio') }} -- "PREP".seed_sales.net_iacv_to_net_arr_ratio

),

sfdc_opportunity_stage AS (

  SELECT
    primary_label::VARCHAR AS primary_label,
    is_won::BOOLEAN        AS is_won
  FROM {{ ref('sfdc_opportunity_stage_source') }} --"PREP".sfdc.sfdc_opportunity_stage_source

),

sfdc_account_snapshot AS (

  SELECT *
  FROM {{ ref('prep_crm_account_daily_snapshot') }} --"PROD".restricted_safe_common_prep.prep_crm_account_daily_snapshot

),

sfdc_user_snapshot AS (

  SELECT *
  FROM {{ ref('prep_crm_user_daily_snapshot') }} --"PROD".common_prep.prep_crm_user_daily_snapshot

),

derived_fields AS (
  SELECT
    source.opportunity_id,
    source.snapshot_date,
    source.snapshot_date_id,
    source.close_date,
    source.opportunity_category,
    source.net_incremental_acv,
    source.stage_name,
    source.is_open,
    source.incremental_acv,
    source.live_order_type_stamped,
    source.order_type_stamped,
    source.net_arr                                        AS raw_net_arr,
    sfdc_opportunity_stage.is_won,
    IFF(
      sfdc_opportunity_stage.is_won = TRUE -- only consider won deals
      AND source.opportunity_category <> 'Contract Reset' -- contract resets have a special way of calculating net iacv -- sfdc_opportunity_live
      AND raw_net_arr <> 0
      AND source.net_incremental_acv <> 0,
      raw_net_arr / source.net_incremental_acv,
      NULL
    )                                                     AS opportunity_based_iacv_to_net_arr_ratio,
    IFF(
      source.user_segment_stamped IS NULL
      OR source.is_open = TRUE, 
      account_owner.crm_user_sales_segment,
      source.user_segment_stamped
    )                                                     AS opportunity_owner_user_segment,
    COALESCE(net_iacv_to_net_arr_ratio.ratio_net_iacv_to_net_arr::FLOAT, 0)   AS segment_order_type_iacv_to_net_arr_ratio,
    DECODE(
      source.net_arr_source,
      'Open Deal', source.incremental_acv * segment_order_type_iacv_to_net_arr_ratio,
      'Closed Lost no Net IACV', source.incremental_acv * segment_order_type_iacv_to_net_arr_ratio,
      'Rest of Closed Deal', source.net_incremental_acv * COALESCE(opportunity_based_iacv_to_net_arr_ratio, segment_order_type_iacv_to_net_arr_ratio),
      NULL
    )                                                     AS calculated_from_ratio_net_arr,
    /*CASE
      WHEN source.stage_name NOT IN
           ('8-Closed Lost', '9-Unqualified', 'Closed Won', '10-Duplicate') -- OPEN DEAL
        THEN COALESCE(source.incremental_acv, 0) *
             COALESCE(segment_order_type_iacv_to_net_arr_ratio, 0)
      WHEN source.stage_name IN ('8-Closed Lost') -- CLOSED LOST DEAL and no Net IACV
        AND COALESCE(source.net_incremental_acv, 0) = 0
        THEN COALESCE(source.incremental_acv, 0) *
             COALESCE(segment_order_type_iacv_to_net_arr_ratio, 0)
      WHEN source.stage_name IN ('8-Closed Lost', 'Closed Won') -- REST of CLOSED DEAL
        THEN COALESCE(source.net_incremental_acv, 0) *
             COALESCE(opportunity_based_iacv_to_net_arr_ratio, segment_order_type_iacv_to_net_arr_ratio)
      ELSE NULL
    END AS calculated_from_ratio_net_arr,*/
    CASE
      WHEN source.snapshot_date::DATE < '2021-02-01' -- All deals before cutoff and that were not updated to Net ARR
        THEN calculated_from_ratio_net_arr
      WHEN source.snapshot_date::DATE >= '2021-02-01'  -- After cutoff date, for all deals earlier than FY19 that are closed and have no net arr
        AND source.close_date::DATE < '2018-02-01'
        AND source.is_open = FALSE 
        AND raw_net_arr = 0
        THEN calculated_from_ratio_net_arr
      ELSE raw_net_arr -- Rest of deals after cut off date
    END                                                   AS net_arr,
    IFF(source.snapshot_date = CURRENT_DATE, TRUE, FALSE) AS is_current

  FROM source
  INNER JOIN sfdc_opportunity_stage
    ON source.stage_name = sfdc_opportunity_stage.primary_label
  LEFT JOIN sfdc_account_snapshot
    ON source.account_id = sfdc_account_snapshot.dim_crm_account_id
      AND source.snapshot_date_id = sfdc_account_snapshot.snapshot_id
  LEFT JOIN sfdc_user_snapshot AS account_owner
    ON sfdc_account_snapshot.dim_crm_user_id = account_owner.dim_crm_user_id
      AND source.snapshot_date_id = account_owner.snapshot_id
  -- Can introduce NULL values as there is not always a matching records    
  LEFT JOIN net_iacv_to_net_arr_ratio
    ON opportunity_owner_user_segment = net_iacv_to_net_arr_ratio.user_segment_stamped
      AND source.order_type_stamped = net_iacv_to_net_arr_ratio.order_type
)

SELECT *
FROM derived_fields
