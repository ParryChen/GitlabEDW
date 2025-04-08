{{ config(materialized='table') }}

{{ simple_cte([
    ('mart_crm_attribution_touchpoint','mart_crm_attribution_touchpoint'),
    ('mart_crm_touchpoint','mart_crm_touchpoint'),
    ('mart_crm_opportunity_daily_snapshot','mart_crm_opportunity_daily_snapshot'),
    ('mart_crm_opportunity','mart_crm_opportunity'),
    ('mart_crm_person','mart_crm_person'),
    ('map_alternative_lead_demographics','map_alternative_lead_demographics'),
    ('mart_crm_attribution_touchpoint','mart_crm_attribution_touchpoint'),
    ('dim_crm_account', 'dim_crm_account'),
    ('fct_campaign','fct_campaign'),
    ('dim_campaign', 'dim_campaign'),
    ('dim_crm_user', 'dim_crm_user'),
    ('sfdc_lead_history', 'sfdc_lead_history_source'),
    ('sfdc_contact_history', 'sfdc_contact_history_source'),
    ('dim_date','dim_date')
]) }},

snapshot_dates AS (
--Snapshot on the 4th day of the current quarter for final previous quarter's numbers.
  SELECT
    date_day,
    LAG(fiscal_year, 1) OVER (ORDER BY date_day)            AS fiscal_year,
    LAG(fiscal_quarter, 1) OVER (ORDER BY date_day)         AS fiscal_quarter,
    LAG(fiscal_quarter_name_fy, 1) OVER (ORDER BY date_day) AS fiscal_quarter_name_fy
  FROM dim_date
  WHERE (day_of_fiscal_quarter = 4 OR (current_day_of_fiscal_quarter - 1 < 4 AND fiscal_quarters_ago = 0))
    AND date_day BETWEEN '2023-01-31' AND CURRENT_DATE - 1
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
    AND date_day = CURRENT_DATE - 1
  ORDER BY 1 DESC
),

opportunity_snapshot_base AS (
  SELECT
    snapshot.*,
    dim_date.day_of_fiscal_quarter_normalised AS pipeline_created_day_of_fiscal_quarter_normalised,
    dim_date.day_of_fiscal_year_normalised    AS pipeline_created_day_of_fiscal_year_normalised
  FROM mart_crm_opportunity_daily_snapshot AS snapshot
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
    touchpoint.bizible_touchpoint_date,
    touchpoint.utm_campaign_date,
    opportunity.snapshot_date                                              AS opportunity_snapshot_date,

    -- Account Info
    opportunity.parent_crm_account_sales_segment,
    opportunity.parent_crm_account_geo,
    opportunity.parent_crm_account_region,
    opportunity.parent_crm_account_area,
    opportunity.crm_account_name                                           AS account_name,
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
    SPLIT_PART(opportunity.report_role_level_2, '_', 2)                    AS report_role_level_2_clean,
    opportunity.report_role_level_3,
    COALESCE(
      SPLIT_PART(opportunity.report_role_level_3, '_', 3),
      SPLIT_PART(opportunity.report_role_level_2, '_', 2)
    )                                                                      AS report_role_level_3_clean,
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
    END                                                                    AS bizible_touchpoint_type,
    touchpoint.bizible_integrated_campaign_grouping,
    touchpoint.touchpoint_sales_stage                                      AS opp_touchpoint_sales_stage,
    CASE
      WHEN opportunity.sales_qualified_source_name = 'SDR Generated'
        AND touchpoint.dim_crm_touchpoint_id IS NULL
        THEN 'SDR Generated'
      WHEN opportunity.sales_qualified_source_name = 'Web Direct Generated'
        AND touchpoint.dim_crm_touchpoint_id IS NULL
        THEN 'Web Direct'
      ELSE touchpoint.bizible_marketing_channel
    END                                                                    AS bizible_marketing_channel,
    CASE
      WHEN opportunity.sales_qualified_source_name = 'SDR Generated'
        AND touchpoint.dim_crm_touchpoint_id IS NULL
        THEN 'SDR Generated.No Touchpoint'
      WHEN opportunity.sales_qualified_source_name = 'Web Direct Generated'
        AND touchpoint.dim_crm_touchpoint_id IS NULL
        THEN 'Web Direct.No Touchpoint'
      ELSE touchpoint.bizible_marketing_channel_path
    END                                                                    AS bizible_marketing_channel_path,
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
    touchpoint.type                                                        AS sfdc_campaign_type,
    touchpoint.gtm_motion,
    touchpoint.account_demographics_sales_segment                          AS person_sales_segment,
    touchpoint.touchpoint_offer_type,
    touchpoint.touchpoint_offer_type_grouped,
    touchpoint.is_mgp_opportunity,
    touchpoint.is_mgp_channel_based,
    touchpoint.keystone_content_name,
    touchpoint.keystone_gitlab_epic,
    touchpoint.keystone_gtm,
    touchpoint.keystone_type,
    touchpoint.keystone_url_slug,
    -- Model Weights
    touchpoint.bizible_count_custom_model                                  AS custom_model_weight,
    touchpoint.gitlab_model_weight,
    touchpoint.time_decay_model_weight,
    touchpoint.data_driven_model_weight,
    -- Metrics
    opportunity.net_arr                                                    AS opp_net_arr,
    COALESCE(
      touchpoint.bizible_count_custom_model,
      CASE
        WHEN opportunity.sales_qualified_source_name IN ('SDR Generated', 'Web Direct Generated')
          THEN 1
        ELSE 0
      END
    )                                                                      AS bizible_count_custom_model,
    opportunity.net_arr * bizible_count_custom_model                       AS custom_net_arr,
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
    opportunity.is_net_arr_pipeline_created                                AS is_eligible_created_pipeline_flag,
    opportunity.is_booked_net_arr                                          AS is_booked_net_arr_flag,
    opportunity.is_open,
    opportunity.is_lost,
    opportunity.is_closed,
    opportunity.is_renewal,
    opportunity.is_refund,
    opportunity.is_credit                                                  AS is_credit_flag,
    opportunity.is_eligible_open_pipeline                                  AS is_eligible_open_pipeline_flag,
    opportunity.is_net_arr_closed_deal                                     AS is_net_arr_closed_deal_flag,
    opportunity.is_eligible_age_analysis                                   AS is_eligible_age_analysis_flag
  FROM opportunity_snapshot_base AS opportunity
  LEFT JOIN mart_crm_attribution_touchpoint AS touchpoint
    ON opportunity.dim_crm_opportunity_id = touchpoint.dim_crm_opportunity_id
  WHERE touchpoint.dim_crm_buyer_touchpoint_id IS NULL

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
    mart_crm_touchpoint.utm_campaign_date,
    opportunity.snapshot_date                                              AS opportunity_snapshot_date,

    -- Account Info
    opportunity.parent_crm_account_sales_segment,
    opportunity.parent_crm_account_geo,
    opportunity.parent_crm_account_region,
    opportunity.parent_crm_account_area,
    opportunity.crm_account_name                                           AS account_name,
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
    SPLIT_PART(opportunity.report_role_level_2, '_', 2)                    AS report_role_level_2_clean,
    opportunity.report_role_level_3,
    COALESCE(
      SPLIT_PART(opportunity.report_role_level_3, '_', 3),
      SPLIT_PART(opportunity.report_role_level_2, '_', 2)
    )                                                                      AS report_role_level_3_clean,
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
    END                                                                    AS bizible_touchpoint_type,
    mart_crm_touchpoint.bizible_integrated_campaign_grouping,
    mart_crm_attribution_touchpoint.touchpoint_sales_stage                 AS opp_touchpoint_sales_stage,
    CASE
      WHEN opportunity.sales_qualified_source_name = 'SDR Generated'
        AND mart_crm_touchpoint.dim_crm_touchpoint_id IS NULL
        THEN 'SDR Generated'
      WHEN opportunity.sales_qualified_source_name = 'Web Direct Generated'
        AND mart_crm_touchpoint.dim_crm_touchpoint_id IS NULL
        THEN 'Web Direct'
      ELSE mart_crm_touchpoint.bizible_marketing_channel
    END                                                                    AS bizible_marketing_channel,
    CASE
      WHEN opportunity.sales_qualified_source_name = 'SDR Generated'
        AND mart_crm_touchpoint.dim_crm_touchpoint_id IS NULL
        THEN 'SDR Generated.No Touchpoint'
      WHEN opportunity.sales_qualified_source_name = 'Web Direct Generated'
        AND mart_crm_touchpoint.dim_crm_touchpoint_id IS NULL
        THEN 'Web Direct.No Touchpoint'
      ELSE mart_crm_touchpoint.bizible_marketing_channel_path
    END                                                                    AS bizible_marketing_channel_path,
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
    mart_crm_touchpoint.type                                               AS sfdc_campaign_type,
    mart_crm_touchpoint.gtm_motion,
    mart_crm_touchpoint.account_demographics_sales_segment                 AS person_sales_segment,
    mart_crm_touchpoint.touchpoint_offer_type,
    mart_crm_touchpoint.touchpoint_offer_type_grouped,
    mart_crm_attribution_touchpoint.is_mgp_opportunity,
    mart_crm_attribution_touchpoint.is_mgp_channel_based,
    mart_crm_touchpoint.keystone_content_name,
    mart_crm_touchpoint.keystone_gitlab_epic,
    mart_crm_touchpoint.keystone_gtm,
    mart_crm_touchpoint.keystone_type,
    mart_crm_touchpoint.keystone_url_slug,
    -- Model Weights
    mart_crm_attribution_touchpoint.bizible_count_custom_model             AS custom_model_weight,
    mart_crm_attribution_touchpoint.gitlab_model_weight,
    mart_crm_attribution_touchpoint.time_decay_model_weight,
    mart_crm_attribution_touchpoint.data_driven_model_weight,
    -- Metrics
    opportunity.net_arr                                                    AS opp_net_arr,
    COALESCE(
      mart_crm_attribution_touchpoint.bizible_count_custom_model,
      CASE
        WHEN opportunity.sales_qualified_source_name IN ('SDR Generated', 'Web Direct Generated')
          THEN 1
        ELSE 0
      END
    )                                                                      AS bizible_count_custom_model,
    opportunity.net_arr * bizible_count_custom_model                       AS custom_net_arr,
    opportunity.net_arr * COALESCE(mart_crm_attribution_touchpoint.gitlab_model_weight, 0)
      AS gitlab_model_net_arr,
    opportunity.net_arr * COALESCE(mart_crm_attribution_touchpoint.time_decay_model_weight, 0)
      AS time_decay_model_net_arr,
    opportunity.net_arr * COALESCE(mart_crm_attribution_touchpoint.data_driven_model_weight, 0)
      AS data_driven_model_net_arr,

    -- Flags
    opportunity.is_sao,
    opportunity.is_won,
    opportunity.is_web_portal_purchase,
    opportunity.fpa_master_bookings_flag,
    opportunity.is_edu_oss,
    opportunity.is_net_arr_pipeline_created                                AS is_eligible_created_pipeline_flag,
    opportunity.is_booked_net_arr                                          AS is_booked_net_arr_flag,
    opportunity.is_open,
    opportunity.is_lost,
    opportunity.is_closed,
    opportunity.is_renewal,
    opportunity.is_refund,
    opportunity.is_credit                                                  AS is_credit_flag,
    opportunity.is_eligible_open_pipeline                                  AS is_eligible_open_pipeline_flag,
    opportunity.is_net_arr_closed_deal                                     AS is_net_arr_closed_deal_flag,
    opportunity.is_eligible_age_analysis                                   AS is_eligible_age_analysis_flag
  FROM opportunity_snapshot_base AS opportunity
  LEFT JOIN mart_crm_attribution_touchpoint
    ON opportunity.dim_crm_opportunity_id = mart_crm_attribution_touchpoint.dim_crm_opportunity_id
  LEFT JOIN mart_crm_touchpoint
    ON mart_crm_attribution_touchpoint.dim_crm_buyer_touchpoint_id = mart_crm_touchpoint.dim_crm_touchpoint_id
  WHERE mart_crm_attribution_touchpoint.dim_crm_buyer_touchpoint_id IS NOT NULL

),

today AS (

  SELECT DISTINCT
    fiscal_year              AS current_fiscal_year,
    first_day_of_fiscal_year AS current_fiscal_year_date
  FROM dim_date
  WHERE date_actual = CURRENT_DATE

),

attribution_touchpoint_opportunity_calculations AS (

  SELECT
    mart_crm_opportunity.dim_crm_opportunity_id,
    mart_crm_attribution_touchpoint.dim_crm_touchpoint_id,
    mart_crm_attribution_touchpoint.custom_net_arr,
    mart_crm_attribution_touchpoint.bizible_count_custom_model,
    mart_crm_opportunity.is_sao,
    mart_crm_opportunity.is_won,
    CASE
      WHEN mart_crm_attribution_touchpoint.dim_crm_touchpoint_id IS NOT NULL THEN mart_crm_opportunity.dim_crm_opportunity_id
    END                                                             AS influenced_opportunity_id,
    SUM(mart_crm_attribution_touchpoint.bizible_count_custom_model) AS custom_opp_created,
    CASE
      WHEN mart_crm_opportunity.is_sao = TRUE
        THEN SUM(mart_crm_attribution_touchpoint.bizible_count_custom_model)
      ELSE 0
    END                                                             AS custom_sao,
    CASE
      WHEN mart_crm_opportunity.is_sao = TRUE
        THEN SUM(mart_crm_attribution_touchpoint.custom_net_arr)
      ELSE 0
    END                                                             AS pipeline_custom_net_arr,
    CASE
      WHEN mart_crm_opportunity.is_won = TRUE
        THEN SUM(mart_crm_attribution_touchpoint.bizible_count_custom_model)
      ELSE 0
    END                                                             AS won_custom,
    CASE
      WHEN mart_crm_opportunity.is_won = TRUE
        THEN SUM(mart_crm_attribution_touchpoint.custom_net_arr)
      ELSE 0
    END                                                             AS won_custom_net_arr
  FROM mart_crm_attribution_touchpoint
  LEFT JOIN mart_crm_opportunity
    ON mart_crm_attribution_touchpoint.dim_crm_opportunity_id = mart_crm_opportunity.dim_crm_opportunity_id
  {{ dbt_utils.group_by(n=6) }}

),

final AS (

  SELECT
  -- IDs
    mart_crm_touchpoint.dim_crm_person_id,
    mart_crm_touchpoint.dim_crm_account_id,
    mgp_final.dim_crm_opportunity_id,
    mart_crm_person.dim_crm_user_id,
    dim_crm_account.dim_parent_crm_account_id,
    fct_campaign.dim_parent_campaign_id,
    mart_crm_opportunity.duplicate_opportunity_id,
    mart_crm_opportunity.crm_business_dev_rep_id,
    mart_crm_person.crm_partner_id,
    mart_crm_opportunity.crm_sales_dev_rep_id,
    mart_crm_touchpoint.dim_campaign_id,
    attribution_touchpoint_opportunity_calculations.influenced_opportunity_id,
    mart_crm_opportunity.dim_crm_user_id                                AS opp_dim_crm_user_id,
    mart_crm_opportunity.owner_id                                       AS opp_owner_id,
    mart_crm_opportunity.primary_campaign_source_id                     AS opp_primary_campaign_source_id,
    mart_crm_person.partner_prospect_id,
    dim_campaign.series_campaign_id,
    mart_crm_opportunity.ssp_id,
    partner_account.dim_crm_account_id                                  AS opp_partner_dim_crm_account_id,

    --Dates
    mart_crm_person.accepted_date,
    mart_crm_person.accepted_date_pt,
    bizible_touchpoint_date.date_id                                     AS bizible_date_range_id,
    bizible_touchpoint_date.first_day_of_week                           AS bizible_date_range_week,
    DATE_TRUNC(MONTH, bizible_touchpoint_date.date_actual)              AS bizible_date_range_month,
    bizible_touchpoint_date.fiscal_quarter_name_fy                      AS bizible_date_range_quarter,
    bizible_touchpoint_date.fiscal_year                                 AS bizible_date_range_year,
    mgp_final.bizible_touchpoint_date,
    fct_campaign.start_date                                             AS campaign_start_date,
    mgp_final.close_date,
    close_date.date_id                                                  AS closed_date_range_id,
    close_date.first_day_of_week                                        AS closed_date_range_week,
    DATE_TRUNC(MONTH, close_date.date_actual)                           AS closed_date_range_month,
    close_date.fiscal_quarter_name_fy                                   AS closed_date_range_quarter,
    close_date.fiscal_year                                              AS closed_date_range_year,
    inquiry_date.date_id                                                AS inquiry_date_range_id,
    inquiry_date.first_day_of_week                                      AS inquiry_date_range_week,
    DATE_TRUNC(MONTH, inquiry_date.date_actual)                         AS inquiry_date_range_month,
    inquiry_date.fiscal_quarter_name_fy                                 AS inquiry_date_range_quarter,
    inquiry_date.fiscal_year                                            AS inquiry_date_range_year,
    mart_crm_person.legacy_mql_date_first_pt,
    mart_crm_person.mql_date_first_pt,
    mart_crm_person.mql_date_latest_pt,
    mql_date.date_id                                                    AS mql_date_range_id,
    mql_date.first_day_of_week                                          AS mql_date_range_week,
    DATE_TRUNC(MONTH, mql_date.date_actual)                             AS mql_date_range_month,
    mql_date.fiscal_quarter_name_fy                                     AS mql_date_range_quarter,
    mql_date.fiscal_year                                                AS mql_date_range_year,
    mart_crm_person.mql_sfdc_date_pt,
    mgp_final.created_date                                              AS opp_created_date,
    opp_created_date.date_id                                            AS opportunity_created_date_range_id,
    opp_created_date.first_day_of_week                                  AS opportunity_created_date_range_week,
    DATE_TRUNC(MONTH, opp_created_date.date_actual)                     AS opportunity_created_date_range_month,
    opp_created_date.fiscal_quarter_name_fy                             AS opportunity_created_date_range_quarter,
    opp_created_date.fiscal_year                                        AS opportunity_created_date_range_year,
    mgp_final.opportunity_snapshot_date,
    mgp_final.pipeline_created_date,
    pipeline_created_date.date_id                                       AS pipeline_created_date_range_id,
    pipeline_created_date.first_day_of_week                             AS pipeline_created_date_range_week,
    DATE_TRUNC(MONTH, pipeline_created_date.date_actual)                AS pipeline_created_date_range_month,
    pipeline_created_date.fiscal_quarter_name_fy                        AS pipeline_created_date_range_quarter,
    pipeline_created_date.fiscal_year                                   AS pipeline_created_date_range_year,
    mart_crm_person.qualifying_date,
    mart_crm_person.qualifying_date_pt,
    mgp_final.sales_accepted_date,
    sales_accepted_date.date_id                                         AS sao_date_range_id,
    sales_accepted_date.first_day_of_week                               AS sao_date_range_week,
    DATE_TRUNC(MONTH, sales_accepted_date.date_actual)                  AS sao_date_range_month,
    sales_accepted_date.fiscal_quarter_name_fy                          AS sao_date_range_quarter,
    sales_accepted_date.fiscal_year                                     AS sao_date_range_year,
    mart_crm_opportunity.subscription_end_date,
    mart_crm_opportunity.subscription_start_date,
    mart_crm_person.true_inquiry_date_pt,
    mgp_final.utm_campaign_date,
    mgp_final.pipeline_created_day_of_fiscal_quarter_normalised,
    mgp_final.pipeline_created_day_of_fiscal_year_normalised,
    mgp_final.pipeline_created_fiscal_quarter_name,
    mgp_final.pipeline_created_fiscal_year,

    --Opportunity Data
    mgp_final.actual_cost,
    mart_crm_opportunity.amount,
    mart_crm_opportunity.critical_deal_flag,
    mgp_final.custom_model_weight,
    mgp_final.custom_net_arr,
    mgp_final.data_driven_model_net_arr,
    mgp_final.data_driven_model_weight,
    mart_crm_opportunity.days_in_stage,
    mart_crm_opportunity.deal_path_engagement,
    mart_crm_opportunity.deal_path_name,
    mart_crm_opportunity.fpa_master_bookings_flag,
    mart_crm_opportunity.invoice_number,
    mart_crm_opportunity.is_booked_net_arr,
    mart_crm_opportunity.is_closed,
    mart_crm_opportunity.is_closed_won,
    mart_crm_opportunity.is_contract_reset,
    CASE
        WHEN mart_crm_opportunity.dr_deal_id IS NOT null
          THEN TRUE
        ELSE FALSE
    END AS is_created_through_deal_registration,
    mgp_final.is_credit_flag,
    mart_crm_opportunity.is_deleted,
    mart_crm_opportunity.is_downgrade,
    mart_crm_opportunity.is_duplicate,
    mart_crm_opportunity.is_edu_oss,
    mgp_final.is_eligible_age_analysis_flag,
    mgp_final.is_eligible_created_pipeline_flag,
    mgp_final.is_eligible_open_pipeline_flag,
    mart_crm_opportunity.is_excluded_from_pipeline_created,
    mart_crm_opportunity.is_jihu_account,
    mgp_final.is_lost,
    mgp_final.is_mgp_channel_based,
    mgp_final.is_mgp_opportunity,
    mart_crm_opportunity.is_net_arr_closed_deal,
    mart_crm_opportunity.is_net_arr_pipeline_created,
    mart_crm_opportunity.is_new_logo_first_order,
    mgp_final.is_open,
    mart_crm_opportunity.is_ps_opp,
    mart_crm_opportunity.is_public_sector_opp,
    mgp_final.is_refund,
    mart_crm_opportunity.is_registration_from_portal,
    mgp_final.is_renewal,
    mgp_final.is_sao,
    mgp_final.is_web_portal_purchase,
    mart_crm_opportunity.is_win_rate_calc,
    mgp_final.is_won,
    mart_crm_opportunity.new_logo_count,
    mart_crm_opportunity.lead_source                                    AS opp_lead_source,
    mgp_final.opp_net_arr,
    mart_crm_opportunity.net_new_source_categories                      AS opp_net_new_source_categories,
    mart_crm_opportunity.order_type                                     AS opp_order_type,
    mart_crm_opportunity.source_buckets                                 AS opp_source_buckets,
    mgp_final.opportunity_category,
    mart_crm_opportunity.opportunity_deal_size,
    mart_crm_opportunity.opportunity_development_representative,
    mart_crm_opportunity.opportunity_name,
    mart_crm_opportunity.opportunity_owner,
    mgp_final.order_type,
    mgp_final.pipe_council_grouping,
    attribution_touchpoint_opportunity_calculations.custom_sao,
    attribution_touchpoint_opportunity_calculations.pipeline_custom_net_arr,
    attribution_touchpoint_opportunity_calculations.won_custom,
    attribution_touchpoint_opportunity_calculations.won_custom_net_arr,
    mart_crm_opportunity.record_type_name,
    mgp_final.report_area,
    mgp_final.report_geo,
    CASE
      WHEN mgp_final.close_date < today.current_fiscal_year_date
        THEN account_owner.crm_user_business_unit
      ELSE opportunity_owner.crm_user_business_unit
    END                                                                 AS report_opportunity_user_business_unit,
    CASE
      WHEN mgp_final.close_date < today.current_fiscal_year_date
        THEN account_owner.crm_user_sub_business_unit
      ELSE opportunity_owner.crm_user_sub_business_unit
    END                                                                 AS report_opportunity_user_sub_business_unit,
    mgp_final.report_region,
    mgp_final.report_role_level_1,
    mgp_final.report_role_level_2,
    mgp_final.report_role_level_2_clean,
    mgp_final.report_role_level_3,
    mgp_final.report_role_level_3_clean,
    mgp_final.report_role_level_4,
    mgp_final.report_role_level_5,
    mart_crm_opportunity.report_role_name,
    mgp_final.report_segment,
    mart_crm_opportunity.resale_partner_name,
    mart_crm_opportunity.sales_path,
    mart_crm_opportunity.sales_qualified_source_grouped,
    mgp_final.sales_qualified_source_name,
    mart_crm_opportunity.sdr_or_bdr,
    mart_crm_opportunity.sdr_pipeline_contribution,
    mgp_final.stage_name,
    mart_crm_opportunity.subscription_end_date,
    mart_crm_opportunity.subscription_start_date,
    mgp_final.subscription_type,
    mgp_final.time_decay_model_net_arr,
    mgp_final.time_decay_model_weight,

    --Account Data
    dim_crm_account.abm_tier,
    mgp_final.account_name,
    dim_crm_account.crm_account_focus_account,
    dim_crm_account.crm_account_gtm_strategy,
    dim_crm_account.crm_account_type,
    dim_crm_account.health_number,
    dim_crm_account.is_first_order_available,
    mgp_final.parent_crm_account_area,
    mgp_final.parent_crm_account_geo,
    mgp_final.parent_crm_account_geo_pubsec_segment,
    mgp_final.parent_crm_account_name,
    mgp_final.parent_crm_account_region,
    mgp_final.parent_crm_account_sales_segment,
    dim_crm_account.parent_crm_account_territory,
    dim_crm_account.parent_crm_account_upa_country,
    partner_account.crm_account_name AS partner_account_name,
    CASE
      WHEN account_owner.is_hybrid_user = 1
        THEN dim_crm_account.parent_crm_account_area
      WHEN mgp_final.close_date < today.current_fiscal_year_date
        THEN account_owner.asm
      WHEN UPPER(opportunity_owner.crm_user_area) = 'ALL'
        THEN dim_crm_account.parent_crm_account_area
      ELSE opportunity_owner.asm
    END                                                                 AS report_opportunity_user_asm,

    --Person Data
    mart_crm_person.account_demographics_area,
    mart_crm_person.account_demographics_geo,
    mart_crm_person.account_demographics_region,
    mart_crm_person.account_demographics_sales_segment,
    mart_crm_person.account_demographics_sales_segment_grouped,
    mart_crm_person.account_demographics_segment_region_grouped,
    mart_crm_person.account_demographics_territory,
    mart_crm_person.account_demographics_upa_country,
    mart_crm_person.behavior_score,
    mart_crm_person.crm_person_status,
    mart_crm_person.email_domain,
    mart_crm_person.email_domain_type,
    mart_crm_person.employee_bucket,
    mart_crm_person.employee_bucket_segment_custom,
    mart_crm_person.employee_count_segment_custom,
    map_alternative_lead_demographics.geo_custom,
    COALESCE(
      map_alternative_lead_demographics.employee_count_segment_custom,
      map_alternative_lead_demographics.employee_bucket_segment_custom)
      AS inferred_employee_segment,
    UPPER(map_alternative_lead_demographics.geo_custom)                 AS inferred_geo,
    mart_crm_person.inquiry_sum,
    mart_crm_person.is_defaulted_trial,
    mart_crm_person.is_exclude_from_reporting,
    mart_crm_person.is_inquiry,
    mart_crm_person.is_lead_source_trial,
    mart_crm_person.is_mql,
    mart_crm_person.is_valuable_signup,
    mart_crm_person.last_utm_campaign,
    mart_crm_person.last_utm_content,
    mart_crm_person.lead_score_classification,
    mart_crm_person.lead_source,
    mart_crm_person.leandata_matched_account_sales_segment,
    mart_crm_person.partner_prospect_status,
    mart_crm_person.person_first_country,
    CASE
      WHEN mart_crm_person.is_first_order_person = TRUE
        THEN '1. New - First Order'
      ELSE '3. Growth'
    END                                                                 AS person_order_type,
    mgp_final.person_sales_segment,
    mart_crm_person.sales_segment_grouped                               AS person_sales_segment_grouped,
    mart_crm_person.sales_segment_name                                  AS person_sales_segment_name,
    mart_crm_person.person_score,
    mart_crm_person.person_status_change,
    mart_crm_person.person_status_update,
    mart_crm_person.prospect_share_status,
    mart_crm_person.sfdc_record_type,
    mart_crm_person.source_buckets,
    mart_crm_person.was_converted_lead,
    mart_crm_person.zoominfo_company_employee_count,

    --Campaign Data
    dim_campaign.alliance_partner_name,
    dim_campaign.bizible_salesforce_campaign,
    fct_campaign.budgeted_cost,
    dim_campaign.campaign_owner,
    dim_campaign.campaign_owner_manager,
    mgp_final.campaign_region,
    dim_campaign.campaign_rep_role_name,
    mgp_final.campaign_sub_region,
    dim_campaign.is_a_channel_partner_involved,
    dim_campaign.is_an_alliance_partner_involved,
    COALESCE (dim_campaign.will_there_be_mdf_funding = 'Yes', FALSE)    AS is_mdf_campaign,
    parent_campaign.campaign_name                                       AS parent_campaign_name,
    dim_campaign.series_campaign_name,
    dim_campaign.sfdc_campaign_region,
    dim_campaign.sfdc_campaign_sub_region,

    --Touchpoint Data
    mart_crm_touchpoint.count_accepted                                  AS accepted_sum,
    mart_crm_touchpoint.bizible_ad_campaign_name,
    mart_crm_touchpoint.bizible_ad_group_name,
    mart_crm_touchpoint.bizible_count_custom_model,
    mart_crm_touchpoint.bizible_count_lead_creation_touch,
    mart_crm_touchpoint.bizible_form_page_utm_asset_type,
    mart_crm_touchpoint.bizible_form_url,
    mart_crm_touchpoint.bizible_form_url_raw,
    mart_crm_touchpoint.bizible_integrated_campaign_grouping,
    mart_crm_touchpoint.bizible_landing_page,
    mart_crm_touchpoint.bizible_landing_page_raw,
    mart_crm_touchpoint.bizible_landing_page_utm_asset_type,
    mart_crm_touchpoint.bizible_marketing_channel,
    mart_crm_touchpoint.bizible_marketing_channel_path,
    mart_crm_touchpoint.bizible_medium,
    mart_crm_touchpoint.bizible_referrer_page,
    mart_crm_touchpoint.bizible_referrer_page_raw,
    mart_crm_touchpoint.bizible_touchpoint_position,
    mart_crm_touchpoint.bizible_touchpoint_source,
    mart_crm_touchpoint.bizible_touchpoint_type,
    mart_crm_touchpoint.bizible_weight_custom_model,
    mart_crm_touchpoint.bizible_weight_first_touch,
    mart_crm_touchpoint.budget_holder,
    mart_crm_touchpoint.channel_partner_name,
    mart_crm_touchpoint.count_true_inquiry,
    mart_crm_touchpoint.devrel_campaign_description,
    mart_crm_touchpoint.devrel_campaign_influence_type,
    mart_crm_touchpoint.devrel_campaign_type,
    mgp_final.gitlab_model_net_arr,
    mgp_final.gitlab_model_weight,
    mart_crm_touchpoint.gtm_motion,
    mart_crm_touchpoint.integrated_budget_holder,
    mart_crm_touchpoint.is_dg_influenced,
    mart_crm_touchpoint.is_dg_sourced,
    mart_crm_touchpoint.is_fmm_influenced,
    mart_crm_touchpoint.is_fmm_sourced,
    mgp_final.keystone_content_name,
    mgp_final.keystone_gitlab_epic,
    mgp_final.keystone_gtm,
    mgp_final.keystone_type,
    mgp_final.keystone_url_slug,
    mgp_final.marketing_review_channel_grouping,
    mart_crm_touchpoint.pre_mql_weight                                  AS mql_sum,
    mart_crm_touchpoint.count_net_new_accepted                          AS new_accepted_sum,
    mart_crm_touchpoint.bizible_count_lead_creation_touch               AS new_lead_created_sum,
    mart_crm_touchpoint.count_net_new_mql                               AS new_mql_sum,
    mgp_final.opp_touchpoint_sales_stage,
    mart_crm_touchpoint.pipe_name,
    mgp_final.sfdc_campaign_type,
    mgp_final.touchpoint_offer_type,
    mgp_final.touchpoint_offer_type_grouped,
    mart_crm_touchpoint.touchpoint_segment,
    mart_crm_touchpoint.touchpoint_type,
    mgp_final.utm_allptnr,
    mgp_final.utm_budget,
    mgp_final.utm_campaign,
    mart_crm_touchpoint.utm_asset_type,
    mart_crm_touchpoint.utm_campaign_agency,
    mart_crm_touchpoint.utm_campaign_budget,
    mart_crm_touchpoint.utm_campaign_gtm,
    mart_crm_touchpoint.utm_campaign_language,
    mart_crm_touchpoint.utm_campaign_name,
    mart_crm_touchpoint.utm_campaign_region,
    mart_crm_touchpoint.utm_campaign_type,
    mgp_final.utm_content,
    mart_crm_touchpoint.utm_content_asset_type,
    mart_crm_touchpoint.utm_content_industry,
    mart_crm_touchpoint.utm_content_offer,
    mgp_final.utm_medium,
    mgp_final.utm_partnerid,
    mgp_final.utm_source,

    --User Data
    user.user_name                                                      AS record_owner_name,
    user.manager_name                                                   AS record_owner_manager,
    user.title                                                          AS record_owner_title,
    user.department                                                     AS record_owner_department,
    user.team                                                           AS record_owner_team,
    manager.manager_name                                                AS record_owner_sales_dev_leader,
    COALESCE (record_owner_title LIKE '%Sales Development%'
    OR record_owner_title LIKE '%Business Development%', FALSE)         AS is_sales_dev_owned_record
  FROM mgp_final
  CROSS JOIN today
  LEFT JOIN mart_crm_touchpoint
    ON mgp_final.dim_crm_touchpoint_id = mart_crm_touchpoint.dim_crm_touchpoint_id
  LEFT JOIN mart_crm_person
    ON mgp_fmart_crm_touchpointinal.dim_crm_person_id = mart_crm_person.dim_crm_person_id
  LEFT JOIN mart_crm_opportunity
    ON mgp_finaol.dim_crm_opportunity_id = mart_crm_opportunity.dim_crm_opportunity_id
  LEFT JOIN map_alternative_lead_demographics
    ON mart_crm_person.dim_crm_person_id = map_alternative_lead_demographics.dim_crm_person_id
  LEFT JOIN dim_date AS bizible_touchpoint_date
    ON mgp_final.bizible_touchpoint_date = bizible_touchpoint_date.date_day
  LEFT JOIN dim_date AS close_date
    ON mgp_final.close_date = bizible_touchpoint_date.date_day
  LEFT JOIN dim_date AS inquiry_date
    ON mart_crm_person.true_inquiry_date_pt = bizible_touchpoint_date.date_day
  LEFT JOIN dim_date AS mql_date
    ON mart_crm_person.mql_date_latest_pt = bizible_touchpoint_date.date_day
  LEFT JOIN dim_date AS opp_created_date
    ON mgp_final.created_date = bizible_touchpoint_date.date_day
  LEFT JOIN dim_date AS pipeline_created_date
    ON mgp_final.pipeline_created_date = bizible_touchpoint_date.date_day
  LEFT JOIN dim_date AS sales_accepted_date
    ON mgp_final.sales_accepted_date = bizible_touchpoint_date.date_day
  LEFT JOIN dim_crm_user AS user
    ON mart_crm_person.dim_crm_user_id = user.dim_crm_user_id
  LEFT JOIN dim_crm_user AS manager
    ON user.manager_id = manager.dim_crm_user_id
  LEFT JOIN dim_campaign
    ON mart_crm_touchpoint.dim_campaign_id = dim_campaign.dim_campaign_id
  LEFT JOIN fct_campaign
    ON mart_crm_touchpoint.dim_campaign_id = fct_campaign.dim_campaign_id
  LEFT JOIN dim_campaign AS parent_campaign
    ON fct_campaign.dim_parent_campaign_id = parent_campaign.dim_campaign_id
  LEFT JOIN attribution_touchpoint_opportunity_calculations
    ON mgp_final.dim_crm_opportunity_id = attribution_touchpoint_opportunity_calculations.dim_crm_opportunity_id
  LEFT JOIN dim_crm_account
    ON mgp_final.dim_crm_account_id = dim_crm_account.dim_crm_account_id
  LEFT JOIN dim_crm_user AS account_owner
    ON dim_crm_account.dim_crm_user_id = account_owner.dim_crm_user_id
  LEFT JOIN dim_crm_user AS opportunity_owner
    ON mart_crm_opportunity.opp_dim_crm_user_id = opportunity_owner.dim_crm_user_id
  LEFT JOIN dim_crm_account partner_account
      ON mart_crm_opportunity.partner_account=partner_account.dim_crm_account_id





)

SELECT *
FROM final
