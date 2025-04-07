{{ config(materialized='table') }}

{{ simple_cte([
    ('mart_crm_attribution_touchpoint','mart_crm_attribution_touchpoint'),
    ('mart_crm_touchpoint','mart_crm_touchpoint'),
    ('mart_crm_opportunity_daily_snapshot','mart_crm_opportunity_daily_snapshot'),
    ('mart_crm_opportunity','mart_crm_opportunity'),
    ('rpt_l2r_campaign_interactions','rpt_l2r_campaign_interactions'),
    ('dim_date','dim_date')
]) }}

,  snapshot_dates AS (
--Snapshot on the 4th day of the current quarter for final previous quarter's numbers.
  SELECT
    date_day,
    LAG(fiscal_year, 1) OVER (ORDER BY date_day) AS fiscal_year,
    LAG(fiscal_quarter, 1) OVER (ORDER BY date_day) AS fiscal_quarter,
    LAG(fiscal_quarter_name_fy, 1) OVER (ORDER BY date_day) AS fiscal_quarter_name_fy
  FROM dim_date 
  WHERE (day_of_fiscal_quarter = 4 OR (current_day_of_fiscal_quarter-1 < 4 AND fiscal_quarters_ago = 0))
    AND date_day BETWEEN '2023-01-31' AND current_date-1
  QUALIFY LAG(fiscal_quarter_name_fy, 1) OVER (ORDER BY date_day) IS NOT NULL
  
  UNION 
--Latest snapshot for current quarter
  SELECT DISTINCT
  date_day,
  fiscal_year,
  fiscal_quarter,
  fiscal_quarter_name_fy
  FROM dim_date 
  WHERE day_of_fiscal_quarter > 4 
    AND date_day = CURRENT_DATE-1
  ORDER BY 1 DESC
  ),

opportunity_snapshot_base AS (
  SELECT
    snapshot.*,
    dim_date.day_of_fiscal_quarter_normalised    AS pipeline_created_day_of_fiscal_quarter_normalised,
    dim_date.day_of_fiscal_year_normalised       AS pipeline_created_day_of_fiscal_year_normalised
  FROM mart_crm_opportunity_daily_snapshot        AS snapshot
  INNER JOIN snapshot_dates
    ON snapshot.snapshot_date = snapshot_dates.date_day
  LEFT JOIN dim_date 
    ON snapshot.pipeline_created_date = dim_date.date_day
  WHERE snapshot_dates.fiscal_quarter_name_fy = snapshot.pipeline_created_fiscal_quarter_name 
    AND snapshot.dim_crm_account_id != '0014M00001kGcORQA0'  -- test account

),

mgp_final AS (
  SELECT 
    -- IDs
    opportunity.dim_crm_opportunity_id,
    opportunity.dim_crm_account_id,
    opportunity.dim_parent_crm_account_id,
    touchpoint.dim_crm_touchpoint_id,

    -- Dates
    opportunity.created_date,
    opportunity.sales_accepted_date,
    opportunity.pipeline_created_date,
    opportunity.pipeline_created_fiscal_quarter_name,
    opportunity.pipeline_created_fiscal_year,
    opportunity.pipeline_created_day_of_fiscal_quarter_normalised,
    opportunity.pipeline_created_day_of_fiscal_year_normalised,
    opportunity.close_date,
    opportunity.close_fiscal_quarter_name,
    mart_crm_touchpoint.bizible_touchpoint_date,
    opportunity.snapshot_date                     AS opportunity_snapshot_date,

    -- Account Info
    opportunity.parent_crm_account_sales_segment,
    opportunity.parent_crm_account_geo,
    opportunity.parent_crm_account_region,
    opportunity.parent_crm_account_area,
    opportunity.crm_account_name                  AS account_name,
    opportunity.parent_crm_account_name,

    -- Opportunity Dimensions
    opportunity.opportunity_category,
    opportunity.subscription_type,
    opportunity.order_type,
    opportunity.new_logo_count,
    opportunity.sales_qualified_source_name,
    opportunity.stage_name,
    opportunity.report_segment,
    opportunity.report_geo,
    opportunity.report_area,
    opportunity.report_region,
    opportunity.parent_crm_account_geo_pubsec_segment,
    opportunity.report_role_level_1,
    opportunity.report_role_level_2,
    SPLIT_PART(opportunity.report_role_level_2, '_', 2)      AS report_role_level_2_clean,
    opportunity.report_role_level_3,
    COALESCE(
      SPLIT_PART(opportunity.report_role_level_3, '_', 3),
      SPLIT_PART(opportunity.report_role_level_2, '_', 2)
    )                                                        AS report_role_level_3_clean,
    opportunity.report_role_level_4,
    opportunity.report_role_level_5,
    opportunity.pipe_council_grouping,

    -- Touchpoint Dimensions
    CASE 
      WHEN opportunity.sales_qualified_source_name = 'SDR Generated' 
        AND touchpoint.dim_crm_touchpoint_id IS NULL
        THEN 'SDR Generated'
      WHEN opportunity.sales_qualified_source_name = 'Web Direct Generated' 
        AND touchpoint.dim_crm_touchpoint_id IS NULL
        THEN 'Web Direct'
      ELSE touchpoint.bizible_touchpoint_type 
    END                                                     AS bizible_touchpoint_type,
    touchpoint.bizible_integrated_campaign_grouping,
    touchpoint.touchpoint_sales_stage                       AS opp_touchpoint_sales_stage,
    CASE 
      WHEN opportunity.sales_qualified_source_name = 'SDR Generated' 
        AND touchpoint.dim_crm_touchpoint_id IS NULL
        THEN 'SDR Generated'
      WHEN opportunity.sales_qualified_source_name = 'Web Direct Generated' 
        AND touchpoint.dim_crm_touchpoint_id IS NULL
        THEN 'Web Direct'
      ELSE touchpoint.bizible_marketing_channel
    END                                                     AS bizible_marketing_channel,
    CASE 
      WHEN opportunity.sales_qualified_source_name = 'SDR Generated' 
        AND touchpoint.dim_crm_touchpoint_id IS NULL
        THEN 'SDR Generated.No Touchpoint'
      WHEN opportunity.sales_qualified_source_name = 'Web Direct Generated' 
        AND touchpoint.dim_crm_touchpoint_id IS NULL
        THEN 'Web Direct.No Touchpoint'
      ELSE touchpoint.bizible_marketing_channel_path
    END                                                     AS bizible_marketing_channel_path,
    touchpoint.marketing_review_channel_grouping,
    touchpoint.bizible_ad_campaign_name,
    touchpoint.bizible_form_url,
    touchpoint.budget_holder,
    touchpoint.campaign_rep_role_name,
    touchpoint.campaign_region,
    touchpoint.campaign_sub_region,
    touchpoint.budgeted_cost,
    touchpoint.actual_cost,
    touchpoint.utm_campaign,
    touchpoint.utm_source,
    touchpoint.utm_medium,
    touchpoint.utm_content,
    touchpoint.utm_budget,
    touchpoint.utm_allptnr,
    touchpoint.utm_partnerid,
    touchpoint.devrel_campaign_type,
    touchpoint.devrel_campaign_description,
    touchpoint.devrel_campaign_influence_type,
    touchpoint.integrated_budget_holder,
    touchpoint.type                                         AS sfdc_campaign_type,
    touchpoint.gtm_motion,
    touchpoint.account_demographics_sales_segment           AS person_sales_segment,
    touchpoint.touchpoint_offer_type,
    touchpoint.touchpoint_offer_type_grouped,
    touchpoint.is_mgp_opportunity,
    touchpoint.is_mgp_channel_based,
    -- Model Weights
    touchpoint.bizible_count_custom_model                   AS custom_model_weight,
    touchpoint.gitlab_model_weight,
    touchpoint.time_decay_model_weight,
    touchpoint.data_driven_model_weight,
    -- Metrics
    opportunity.net_arr                                     AS opp_net_arr,
    COALESCE(
      touchpoint.bizible_count_custom_model, 
      CASE 
        WHEN opportunity.sales_qualified_source_name IN ('SDR Generated', 'Web Direct Generated')
          THEN 1
        ELSE 0
      END
    )                                                       AS bizible_count_custom_model,
    opportunity.net_arr * bizible_count_custom_model        AS custom_net_arr,
    opportunity.net_arr * COALESCE(touchpoint.gitlab_model_weight, 0) 
                                                           AS gitlab_model_net_arr,
    opportunity.net_arr * COALESCE(touchpoint.time_decay_model_weight, 0) 
                                                           AS time_decay_model_net_arr,
    opportunity.net_arr * COALESCE(touchpoint.data_driven_model_weight, 0) 
                                                           AS data_driven_model_net_arr,
    
    -- Flags
    opportunity.is_sao,
    opportunity.is_won,
    opportunity.is_web_portal_purchase,
    opportunity.fpa_master_bookings_flag,
    opportunity.is_edu_oss,
    opportunity.is_net_arr_pipeline_created                 AS is_eligible_created_pipeline_flag,
    opportunity.is_booked_net_arr                           AS is_booked_net_arr_flag,
    opportunity.is_open,
    opportunity.is_lost,
    opportunity.is_closed,
    opportunity.is_renewal,
    opportunity.is_refund,
    opportunity.is_credit                                   AS is_credit_flag,
    opportunity.is_eligible_open_pipeline                   AS is_eligible_open_pipeline_flag,
    opportunity.is_net_arr_closed_deal                      AS is_net_arr_closed_deal_flag,
    opportunity.is_eligible_age_analysis                    AS is_eligible_age_analysis_flag
  FROM opportunity_snapshot_base                            AS opportunity
  LEFT JOIN mart_crm_attribution_touchpoint                 AS touchpoint 
    ON opportunity.dim_crm_opportunity_id = touchpoint.dim_crm_opportunity_id
  UNION ALL
  SELECT
    -- IDs
    opportunity.dim_crm_opportunity_id,
    opportunity.dim_crm_account_id,
    opportunity.dim_parent_crm_account_id,
    mart_crm_touchpoint.dim_crm_touchpoint_id,

    -- Dates
    opportunity.created_date,
    opportunity.sales_accepted_date,
    opportunity.pipeline_created_date,
    opportunity.pipeline_created_fiscal_quarter_name,
    opportunity.pipeline_created_fiscal_year,
    opportunity.pipeline_created_day_of_fiscal_quarter_normalised,
    opportunity.pipeline_created_day_of_fiscal_year_normalised,
    opportunity.close_date,
    opportunity.close_fiscal_quarter_name,
    mart_crm_touchpoint.bizible_touchpoint_date,
    opportunity.snapshot_date                     AS opportunity_snapshot_date,

    -- Account Info
    opportunity.parent_crm_account_sales_segment,
    opportunity.parent_crm_account_geo,
    opportunity.parent_crm_account_region,
    opportunity.parent_crm_account_area,
    opportunity.crm_account_name                  AS account_name,
    opportunity.parent_crm_account_name,

    -- Opportunity Dimensions
    opportunity.opportunity_category,
    opportunity.subscription_type,
    opportunity.order_type,
    opportunity.new_logo_count,
    opportunity.sales_qualified_source_name,
    opportunity.stage_name,
    opportunity.report_segment,
    opportunity.report_geo,
    opportunity.report_area,
    opportunity.report_region,
    opportunity.parent_crm_account_geo_pubsec_segment,
    opportunity.report_role_level_1,
    opportunity.report_role_level_2,
    SPLIT_PART(opportunity.report_role_level_2, '_', 2)      AS report_role_level_2_clean,
    opportunity.report_role_level_3,
    COALESCE(
      SPLIT_PART(opportunity.report_role_level_3, '_', 3),
      SPLIT_PART(opportunity.report_role_level_2, '_', 2)
    )                                                        AS report_role_level_3_clean,
    opportunity.report_role_level_4,
    opportunity.report_role_level_5,
    opportunity.pipe_council_grouping,

    -- Touchpoint Dimensions
    CASE 
      WHEN opportunity.sales_qualified_source_name = 'SDR Generated' 
        AND mart_crm_touchpoint.dim_crm_touchpoint_id IS NULL
        THEN 'SDR Generated'
      WHEN opportunity.sales_qualified_source_name = 'Web Direct Generated' 
        AND mart_crm_touchpoint.dim_crm_touchpoint_id IS NULL
        THEN 'Web Direct'
      ELSE mart_crm_touchpoint.bizible_touchpoint_type 
    END                                                     AS bizible_touchpoint_type,
    mart_crm_touchpoint.bizible_integrated_campaign_grouping,
    mart_crm_touchpoint.touchpoint_sales_stage                       AS opp_touchpoint_sales_stage,
    CASE 
      WHEN opportunity.sales_qualified_source_name = 'SDR Generated' 
        AND mart_crm_touchpoint.dim_crm_touchpoint_id IS NULL
        THEN 'SDR Generated'
      WHEN opportunity.sales_qualified_source_name = 'Web Direct Generated' 
        AND mart_crm_touchpoint.dim_crm_touchpoint_id IS NULL
        THEN 'Web Direct'
      ELSE mart_crm_touchpoint.bizible_marketing_channel
    END                                                     AS bizible_marketing_channel,
    CASE 
      WHEN opportunity.sales_qualified_source_name = 'SDR Generated' 
        AND mart_crm_touchpoint.dim_crm_touchpoint_id IS NULL
        THEN 'SDR Generated.No Touchpoint'
      WHEN opportunity.sales_qualified_source_name = 'Web Direct Generated' 
        AND mart_crm_touchpoint.dim_crm_touchpoint_id IS NULL
        THEN 'Web Direct.No Touchpoint'
      ELSE mart_crm_touchpoint.bizible_marketing_channel_path
    END                                                     AS bizible_marketing_channel_path,
    mart_crm_touchpoint.marketing_review_channel_grouping,
    mart_crm_touchpoint.bizible_ad_campaign_name,
    mart_crm_touchpoint.bizible_form_url,
    mart_crm_touchpoint.budget_holder,
    mart_crm_touchpoint.campaign_rep_role_name,
    mart_crm_touchpoint.campaign_region,
    mart_crm_touchpoint.campaign_sub_region,
    mart_crm_touchpoint.budgeted_cost,
    mart_crm_touchpoint.actual_cost,
    mart_crm_touchpoint.utm_campaign,
    mart_crm_touchpoint.utm_source,
    mart_crm_touchpoint.utm_medium,
    mart_crm_touchpoint.utm_content,
    mart_crm_touchpoint.utm_budget,
    mart_crm_touchpoint.utm_allptnr,
    mart_crm_touchpoint.utm_partnerid,
    mart_crm_touchpoint.devrel_campaign_type,
    mart_crm_touchpoint.devrel_campaign_description,
    mart_crm_touchpoint.devrel_campaign_influence_type,
    mart_crm_touchpoint.integrated_budget_holder,
    mart_crm_touchpoint.type                                         AS sfdc_campaign_type,
    mart_crm_touchpoint.gtm_motion,
    mart_crm_touchpoint.account_demographics_sales_segment           AS person_sales_segment,
    mart_crm_touchpoint.touchpoint_offer_type,
    mart_crm_touchpoint.touchpoint_offer_type_grouped,
    NULL                                                   AS is_mgp_opportunity,
    NULL                                                   AS is_mgp_channel_based,
    -- Model Weights
    NULL                                                   AS custom_model_weight,
    NULL                                                   AS gitlab_model_weight,
    NULL                                                   AS time_decay_model_weight,
    NULL                                                   AS data_driven_model_weight,
    -- Metrics
    opportunity.net_arr                                    AS opp_net_arr,
    NULL                                                   AS bizible_count_custom_model,
    NULL                                                   AS custom_net_arr,
    NULL                                                   AS gitlab_model_net_arr,
    NULL                                                   AS time_decay_model_net_arr,
    NULL                                                   AS data_driven_model_net_arr,
    
    -- Flags
    opportunity.is_sao,
    opportunity.is_won,
    opportunity.is_web_portal_purchase,
    opportunity.fpa_master_bookings_flag,
    opportunity.is_edu_oss,
    opportunity.is_net_arr_pipeline_created                 AS is_eligible_created_pipeline_flag,
    opportunity.is_booked_net_arr                           AS is_booked_net_arr_flag,
    opportunity.is_open,
    opportunity.is_lost,
    opportunity.is_closed,
    opportunity.is_renewal,
    opportunity.is_refund,
    opportunity.is_credit                                   AS is_credit_flag,
    opportunity.is_eligible_open_pipeline                   AS is_eligible_open_pipeline_flag,
    opportunity.is_net_arr_closed_deal                      AS is_net_arr_closed_deal_flag,
    opportunity.is_eligible_age_analysis                    AS is_eligible_age_analysis_flag
  FROM opportunity_snapshot_base                            AS opportunity
  LEFT JOIN mart_crm_attribution_touchpoint                 AS touchpoint 
    ON opportunity.dim_crm_opportunity_id = touchpoint.dim_crm_opportunity_id
  LEFT JOIN mart_crm_touchpoint
    ON touchpoint.dim_crm_buyer_touchpoint_id=mart_crm_touchpoint.dim_crm_touchpoint_id

), 

final AS (

  SELECT
  -- IDs
    rpt_l2r_campaign_interactions.dim_crm_person_id,
    rpt_l2r_campaign_interactions.dim_crm_account_id,
    mgp_final.dim_crm_opportunity_id,
    rpt_l2r_campaign_interactions.dim_crm_user_id,
    rpt_l2r_campaign_interactions.dim_parent_crm_account_id,
    rpt_l2r_campaign_interactions.dim_parent_campaign_id,
    rpt_l2r_campaign_interactions.duplicate_opportunity_id,
    rpt_l2r_campaign_interactions.crm_business_dev_rep_id,
    rpt_l2r_campaign_interactions.crm_partner_id,
    rpt_l2r_campaign_interactions.crm_sales_dev_rep_id,
    rpt_l2r_campaign_interactions.dim_campaign_id,
    rpt_l2r_campaign_interactions.influenced_opportunity_id,

  --Dates
    rpt_l2r_campaign_interactions.accepted_date,
    rpt_l2r_campaign_interactions.accepted_date_pt,
    rpt_l2r_campaign_interactions.bizible_date_range_id,
    rpt_l2r_campaign_interactions.bizible_date_range_week,
    rpt_l2r_campaign_interactions.bizible_date_range_month,
    rpt_l2r_campaign_interactions.bizible_date_range_quarter,
    rpt_l2r_campaign_interactions.bizible_date_range_year,
    rpt_l2r_campaign_interactions.bizible_touchpoint_date,
    rpt_l2r_campaign_interactions.campaign_start_date,
    rpt_l2r_campaign_interactions.close_date,
    rpt_l2r_campaign_interactions.closed_date_range_id,
    rpt_l2r_campaign_interactions.closed_date_range_week,
    rpt_l2r_campaign_interactions.closed_date_range_month,
    rpt_l2r_campaign_interactions.closed_date_range_quarter,
    rpt_l2r_campaign_interactions.closed_date_range_year,
    rpt_l2r_campaign_interactions.inquiry_date_range_id,
    rpt_l2r_campaign_interactions.inquiry_date_range_week,
    rpt_l2r_campaign_interactions.inquiry_date_range_month,
    rpt_l2r_campaign_interactions.inquiry_date_range_quarter,
    rpt_l2r_campaign_interactions.inquiry_date_range_year,
    rpt_l2r_campaign_interactions.legacy_mql_date_first_pt,
    rpt_l2r_campaign_interactions.mql_date_first_pt,
    rpt_l2r_campaign_interactions.mql_date_latest_pt,
    rpt_l2r_campaign_interactions.mql_date_range_id,
    rpt_l2r_campaign_interactions.mql_date_range_week,
    rpt_l2r_campaign_interactions.mql_date_range_month,
    rpt_l2r_campaign_interactions.mql_date_range_quarter,
    rpt_l2r_campaign_interactions.mql_date_range_year,
    rpt_l2r_campaign_interactions.mql_sfdc_date_pt,
    rpt_l2r_campaign_interactions.opp_created_date,
    rpt_l2r_campaign_interactions.opportunity_created_date_range_id,
    rpt_l2r_campaign_interactions.opportunity_created_date_range_week,
    rpt_l2r_campaign_interactions.opportunity_created_date_range_month,
    rpt_l2r_campaign_interactions.opportunity_created_date_range_quarter,
    rpt_l2r_campaign_interactions.opportunity_created_date_range_year,
    mgp_final.opportunity_snapshot_date,
    rpt_l2r_campaign_interactions.pipeline_created_date,
    rpt_l2r_campaign_interactions.pipeline_created_date_range_id,
    rpt_l2r_campaign_interactions.pipeline_created_date_range_week,
    rpt_l2r_campaign_interactions.pipeline_created_date_range_month,
    rpt_l2r_campaign_interactions.pipeline_created_date_range_quarter,
    rpt_l2r_campaign_interactions.pipeline_created_date_range_year,
    rpt_l2r_campaign_interactions.qualifying_date,
    rpt_l2r_campaign_interactions.qualifying_date_pt,
    rpt_l2r_campaign_interactions.sales_accepted_date,
    rpt_l2r_campaign_interactions.sao_date_range_id,
    rpt_l2r_campaign_interactions.sao_date_range_week,
    rpt_l2r_campaign_interactions.sao_date_range_month,
    rpt_l2r_campaign_interactions.sao_date_range_quarter,
    rpt_l2r_campaign_interactions.sao_date_range_year,
    rpt_l2r_campaign_interactions.subscription_end_date,
    rpt_l2r_campaign_interactions.subscription_start_date,
    rpt_l2r_campaign_interactions.true_inquiry_date_pt,
    rpt_l2r_campaign_interactions.utm_campaign_date,

  --Opportunity Data
    rpt_l2r_campaign_interactions.accepted_sum,
    rpt_l2r_campaign_interactions.actual_cost,
    rpt_l2r_campaign_interactions.amount,
    rpt_l2r_campaign_interactions.critical_deal_flag,
    mgp_final.custom_model_weight,
    mgp_final.custom_net_arr,
    rpt_l2r_campaign_interactions.custom_sao,
    mgp_final.data_driven_model_net_arr,
    mgp_final.data_driven_model_weight,
    rpt_l2r_campaign_interactions.days_in_stage,
    rpt_l2r_campaign_interactions.deal_path_engagement,
    rpt_l2r_campaign_interactions.deal_path_name,
    rpt_l2r_campaign_interactions.fpa_master_bookings_flag,
    rpt_l2r_campaign_interactions.invoice_number,
    rpt_l2r_campaign_interactions.is_booked_net_arr,
    rpt_l2r_campaign_interactions.is_closed,
    rpt_l2r_campaign_interactions.is_closed_won,
    rpt_l2r_campaign_interactions.is_contract_reset,
    rpt_l2r_campaign_interactions.is_created_through_deal_registration,
    mgp_final.is_credit_flag,
    rpt_l2r_campaign_interactions.is_deleted,
    rpt_l2r_campaign_interactions.is_downgrade,
    rpt_l2r_campaign_interactions.is_duplicate,
    rpt_l2r_campaign_interactions.is_edu_oss,
    mgp_final.is_eligible_age_analysis_flag,
    mgp_final.is_eligible_created_pipeline_flag,
    mgp_final.is_eligible_open_pipeline_flag,
    rpt_l2r_campaign_interactions.is_excluded_from_pipeline_created,
    rpt_l2r_campaign_interactions.
    rpt_l2r_campaign_interactions.
    rpt_l2r_campaign_interactions.
    rpt_l2r_campaign_interactions.
    rpt_l2r_campaign_interactions.
    rpt_l2r_campaign_interactions.
    rpt_l2r_campaign_interactions.
    rpt_l2r_campaign_interactions.
    rpt_l2r_campaign_interactions.
    rpt_l2r_campaign_interactions.
    rpt_l2r_campaign_interactions.

  --Account Data
    rpt_l2r_campaign_interactions.abm_tier,
    rpt_l2r_campaign_interactions.account_demographics_area,
    rpt_l2r_campaign_interactions.account_demographics_geo,
    rpt_l2r_campaign_interactions.account_demographics_region,
    rpt_l2r_campaign_interactions.account_demographics_sales_segment,
    rpt_l2r_campaign_interactions.account_demographics_sales_segment_grouped,
    rpt_l2r_campaign_interactions.account_demographics_segment_region_grouped,
    rpt_l2r_campaign_interactions.account_demographics_territory,
    rpt_l2r_campaign_interactions.account_demographics_upa_country,
    mgp_final.account_name,
    rpt_l2r_campaign_interactions.crm_account_focus_account,
    rpt_l2r_campaign_interactions.crm_account_gtm_strategy,
    rpt_l2r_campaign_interactions.crm_account_type,
    rpt_l2r_campaign_interactions.employee_bucket,
    rpt_l2r_campaign_interactions.employee_bucket_segment_custom,
    rpt_l2r_campaign_interactions.employee_count_segment_custom,
    rpt_l2r_campaign_interactions.health_number,
    rpt_l2r_campaign_interactions.is_first_order_available,
    rpt_l2r_campaign_interactions.
    rpt_l2r_campaign_interactions.
    rpt_l2r_campaign_interactions.
    rpt_l2r_campaign_interactions.
    rpt_l2r_campaign_interactions.
    rpt_l2r_campaign_interactions.
    rpt_l2r_campaign_interactions.

  --Person Data
    rpt_l2r_campaign_interactions.behavior_score,
    rpt_l2r_campaign_interactions.count_true_inquiry,
    rpt_l2r_campaign_interactions.crm_person_status,
    rpt_l2r_campaign_interactions.email_domain,
    rpt_l2r_campaign_interactions.email_domain_type,
    rpt_l2r_campaign_interactions.geo_custom,
    rpt_l2r_campaign_interactions.inferred_employee_segment,
    rpt_l2r_campaign_interactions.inferred_geo,
    rpt_l2r_campaign_interactions.inquiry_sum,
    rpt_l2r_campaign_interactions.is_defaulted_trial,
    rpt_l2r_campaign_interactions.is_exclude_from_reporting,
    rpt_l2r_campaign_interactions.is_inquiry,
    rpt_l2r_campaign_interactions.
    rpt_l2r_campaign_interactions.
  
  --Campaign Data
    rpt_l2r_campaign_interactions.alliance_partner_name,
    rpt_l2r_campaign_interactions.bizible_salesforce_campaign,
    rpt_l2r_campaign_interactions.budgeted_cost,
    rpt_l2r_campaign_interactions.campaign_owner,
    rpt_l2r_campaign_interactions.campaign_owner_manager,
    mgp_final.campaign_region,
    rpt_l2r_campaign_interactions.campaign_rep_role_name,
    mgp_final.campaign_sub_region,
    rpt_l2r_campaign_interactions.is_a_channel_partner_involved,
    rpt_l2r_campaign_interactions.is_an_alliance_partner_involved,
    rpt_l2r_campaign_interactions.
    rpt_l2r_campaign_interactions.

  --Touchpoint Data
    rpt_l2r_campaign_interactions.bizible_ad_campaign_name,
    rpt_l2r_campaign_interactions.bizible_ad_group_name,
    rpt_l2r_campaign_interactions.bizible_count_custom_model,
    rpt_l2r_campaign_interactions.bizible_count_lead_creation_touch,
    rpt_l2r_campaign_interactions.bizible_form_page_utm_asset_type,
    rpt_l2r_campaign_interactions.bizible_form_url,
    rpt_l2r_campaign_interactions.bizible_form_url_raw,
    rpt_l2r_campaign_interactions.bizible_integrated_campaign_grouping,
    rpt_l2r_campaign_interactions.bizible_landing_page,
    rpt_l2r_campaign_interactions.bizible_landing_page_raw,
    rpt_l2r_campaign_interactions.bizible_landing_page_utm_asset_type,
    rpt_l2r_campaign_interactions.bizible_marketing_channel,
    rpt_l2r_campaign_interactions.bizible_marketing_channel_path,
    rpt_l2r_campaign_interactions.bizible_medium,
    rpt_l2r_campaign_interactions.bizible_referrer_page,
    rpt_l2r_campaign_interactions.bizible_referrer_page_raw,
    rpt_l2r_campaign_interactions.bizible_touchpoint_position,
    rpt_l2r_campaign_interactions.bizible_touchpoint_source,
    rpt_l2r_campaign_interactions.bizible_touchpoint_type,
    rpt_l2r_campaign_interactions.bizible_weight_custom_model,
    rpt_l2r_campaign_interactions.bizible_weight_first_touch,
    rpt_l2r_campaign_interactions.budget_holder,
    rpt_l2r_campaign_interactions.channel_partner_name,
    rpt_l2r_campaign_interactions.devrel_campaign_description,
    rpt_l2r_campaign_interactions.devrel_campaign_influence_type,
    rpt_l2r_campaign_interactions.devrel_campaign_type,
    mgp_final.gitlab_model_net_arr,
    mgp_final.gitlab_model_weight,
    rpt_l2r_campaign_interactions.gtm_motion,
    rpt_l2r_campaign_interactions.integrated_budget_holder,
    rpt_l2r_campaign_interactions.is_dg_influenced,
    rpt_l2r_campaign_interactions.is_dg_sourced,
    rpt_l2r_campaign_interactions.is_fmm_influenced,
    rpt_l2r_campaign_interactions.is_fmm_sourced,
    rpt_l2r_campaign_interactions.
    rpt_l2r_campaign_interactions.
    rpt_l2r_campaign_interactions.
    rpt_l2r_campaign_interactions.

  FROM mgp_final
  LEFT JOIN rpt_l2r_campaign_interactions
    ON mgp_final.dim_crm_account_id=rpt_l2r_campaign_interactions.dim_crm_account_id
      AND mgp_final.dim_crm_touchpoint_id=rpt_l2r_campaign_interactions.dim_crm_touchpoint_id

)

SELECT *
FROM final
